///|
let default_excludes : Array[String] = [
  "vendor", "build", "Pods", "node_modules", "DerivedData",
]

///|
pub fn language_of(path : String) -> @lint.Language? {
  if path.has_suffix(".kt") {
    Some(Kotlin)
  } else if path.has_suffix(".swift") {
    Some(Swift)
  } else if path.has_suffix(".php") {
    Some(Php)
  } else {
    None
  }
}

///|
pub fn is_excluded(name : String, excludes : Array[String]) -> Bool {
  name.has_prefix(".") ||
  default_excludes.contains(name) ||
  excludes.contains(name)
}

///|
pub struct Collected {
  sources : Array[(String, String)]
  errors : Array[String]
  ignore_files : Array[String]
}

///|
fn join(directory : String, name : String) -> String {
  if directory.has_suffix("/") {
    directory + name
  } else {
    directory + "/" + name
  }
}

///|
priv struct Ignores {
  rules : Array[(String, @gitignore.Rules)]
}

///|
fn slashed(path : String) -> String {
  path.replace_all(old="\\", new="/")
}

///|
fn drive_of(path : String) -> String {
  if path.length() >= 2 && path[1] == ':' {
    let letter = path[0]
    if (letter >= 'a' && letter <= 'z') || (letter >= 'A' && letter <= 'Z') {
      return path[:2].to_owned()
    }
  }
  ""
}

///|
fn is_absolute(path : String) -> Bool {
  path.has_prefix("/") || !drive_of(path).is_empty()
}

///|
fn normalize(path : String) -> String {
  let unified = slashed(path)
  let drive = drive_of(unified)
  let parts : Array[String] = []
  for part in unified[drive.length():].split("/") {
    let text = part.to_owned()
    if text.is_empty() || text == "." {
      continue
    }
    if text == ".." {
      if !parts.is_empty() {
        ignore(parts.pop())
      }
    } else {
      parts.push(text)
    }
  }
  drive + "/" + parts.join("/")
}

///|
fn absolute(path : String) -> String? {
  if is_absolute(slashed(path)) {
    Some(normalize(path))
  } else {
    @env.current_dir().map(fn(directory) { normalize(directory + "/" + path) })
  }
}

///|
fn parent_of(path : String) -> String? {
  let drive = drive_of(path)
  let root = drive + "/"
  if path == root {
    return None
  }
  let index = path.rev_find("/").unwrap_or(0)
  if index > drive.length() {
    Some(path[:index].to_owned())
  } else if is_absolute(path) {
    Some(root)
  } else {
    None
  }
}

///|
fn read_ignore_file(file : String, collected : Collected) -> @gitignore.Rules? {
  if !@fs.path_exists(file) {
    return None
  }
  let text = @fs.read_file_to_string(file) catch { _ => return None }
  if !collected.ignore_files.contains(file) {
    collected.ignore_files.push(file)
  }
  Some(@gitignore.Rules::parse(text))
}

///|
fn load_rules(location : String, collected : Collected) -> @gitignore.Rules? {
  read_ignore_file(join(location, ".gitignore"), collected)
}

///|
fn non_empty_env(name : String) -> String? {
  match @env.get_env_var(name) {
    Some(value) if !value.is_empty() => Some(value)
    _ => None
  }
}

///|
fn global_ignore_file() -> String? {
  match non_empty_env("XDG_CONFIG_HOME") {
    Some(directory) => Some(join(directory, "git/ignore"))
    None =>
      match non_empty_env("HOME") {
        Some(home) => Some(join(home, ".config/git/ignore"))
        None =>
          non_empty_env("USERPROFILE").map(fn(profile) {
            join(profile, ".config/git/ignore")
          })
      }
  }
}

///|
fn repository_root(start : String) -> (String?, Array[String]) {
  let chain : Array[String] = []
  let mut current : String? = Some(start)
  while true {
    match current {
      Some(directory) => {
        if @fs.path_exists(join(directory, ".git")) {
          return (Some(directory), chain)
        }
        chain.push(directory)
        current = parent_of(directory)
      }
      None => break
    }
  }
  (None, chain)
}

///|
fn inherited_rules(
  start : String,
  global : Bool,
  collected : Collected,
) -> Array[(String, @gitignore.Rules)] {
  let result : Array[(String, @gitignore.Rules)] = []
  let (root, below) = repository_root(start)
  let repository = match root {
    Some(directory) => directory
    None => return result
  }
  if global {
    match global_ignore_file() {
      Some(file) =>
        match read_ignore_file(file, collected) {
          Some(rules) => result.push((repository, rules))
          None => ()
        }
      None => ()
    }
    match read_ignore_file(join(repository, ".git/info/exclude"), collected) {
      Some(rules) => result.push((repository, rules))
      None => ()
    }
  }
  if repository != start {
    match load_rules(repository, collected) {
      Some(rules) => result.push((repository, rules))
      None => ()
    }
  }
  let mut index = below.length() - 1
  while index >= 1 {
    match load_rules(below[index], collected) {
      Some(rules) => result.push((below[index], rules))
      None => ()
    }
    index -= 1
  }
  result
}

///|
fn is_ignored(ignores : Ignores, path : String, is_directory : Bool) -> Bool {
  let mut index = ignores.rules.length() - 1
  while index >= 0 {
    let (base, rules) = ignores.rules[index]
    let prefix = if base.has_suffix("/") { base } else { base + "/" }
    if path.has_prefix(prefix) {
      match
        rules.verdict(path[prefix.length():].to_owned(), is_dir=is_directory) {
        Ignored => return true
        Allowed => return false
        NoMatch => ()
      }
    }
    index -= 1
  }
  false
}

///|
fn visit(
  path : String,
  location : String,
  is_directory : Bool,
  excludes : Array[String],
  ignores : Ignores?,
  collected : Collected,
) -> Unit {
  if is_directory {
    let names = @fs.read_dir(path) catch {
      @fs.IOError(message) => {
        collected.errors.push("\{path}: \{message}")
        return
      }
    }
    let sorted = names.to_owned()
    sorted.sort_by(fn(a, b) { a.lexical_compare(b) })
    let pushed = match ignores {
      Some(stack) =>
        match load_rules(location, collected) {
          Some(rules) => {
            stack.rules.push((location, rules))
            true
          }
          None => false
        }
      None => false
    }
    for name in sorted {
      let child = join(path, name)
      if is_excluded(name, excludes) || !@fs.path_exists(child) {
        continue
      }
      let child_is_directory = @fs.is_dir(child) catch { _ => false }
      if !child_is_directory && language_of(child) is None {
        continue
      }
      let child_location = join(location, name)
      match ignores {
        Some(stack) =>
          if is_ignored(stack, child_location, child_is_directory) {
            continue
          }
        None => ()
      }
      visit(
        child, child_location, child_is_directory, excludes, ignores, collected,
      )
    }
    if pushed {
      ignore(ignores.unwrap().rules.pop())
    }
  } else if language_of(path) is Some(_) {
    let text = @fs.read_file_to_string(path) catch {
      @fs.IOError(message) => {
        collected.errors.push("\{path}: \{message}")
        return
      }
    }
    collected.sources.push((path, text))
  }
}

///|
pub fn collect_sources(
  paths : Array[String],
  excludes : Array[String],
  gitignore~ : Bool = true,
  global_gitignore~ : Bool = true,
) -> Collected {
  let collected : Collected = { sources: [], errors: [], ignore_files: [], }
  for path in paths {
    let location = absolute(path).unwrap_or(path)
    let ignores = if gitignore {
      Some({ rules: inherited_rules(location, global_gitignore, collected), })
    } else {
      None
    }
    let is_directory = @fs.is_dir(path) catch {
      @fs.IOError(message) => {
        collected.errors.push("\{path}: \{message}")
        continue
      }
    }
    visit(path, location, is_directory, excludes, ignores, collected)
  }
  collected
}

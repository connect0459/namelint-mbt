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
fn normalize(path : String) -> String {
  let parts : Array[String] = []
  for part in path.split("/") {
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
  "/" + parts.join("/")
}

///|
fn absolute(path : String) -> String? {
  if path.has_prefix("/") {
    Some(normalize(path))
  } else {
    @env.current_dir().map(fn(directory) { normalize(directory + "/" + path) })
  }
}

///|
fn parent_of(path : String) -> String? {
  let index = path.rev_find("/").unwrap_or(0)
  if index > 0 {
    Some(path[:index].to_owned())
  } else if path.has_prefix("/") && path.length() > 1 {
    Some("/")
  } else {
    None
  }
}

///|
fn load_rules(directory : String) -> @gitignore.Rules? {
  let file = join(directory, ".gitignore")
  if !@fs.path_exists(file) {
    return None
  }
  let text = @fs.read_file_to_string(file) catch { _ => return None }
  Some(@gitignore.Rules::parse(text))
}

///|
fn inherited_rules(start : String) -> Array[(String, @gitignore.Rules)] {
  let chain : Array[String] = []
  let mut current : String? = parent_of(start)
  let mut root : String? = None
  if @fs.path_exists(join(start, ".git")) {
    return []
  }
  while true {
    match current {
      Some(directory) => {
        chain.push(directory)
        if @fs.path_exists(join(directory, ".git")) {
          root = Some(directory)
          break
        }
        current = parent_of(directory)
      }
      None => break
    }
  }
  let result : Array[(String, @gitignore.Rules)] = []
  if root is None {
    return result
  }
  let mut index = chain.length() - 1
  while index >= 0 {
    match load_rules(chain[index]) {
      Some(rules) => result.push((chain[index], rules))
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
        match load_rules(path) {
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
) -> Collected {
  let collected : Collected = { sources: [], errors: [], }
  for path in paths {
    let location = absolute(path).unwrap_or(path)
    let ignores = if gitignore {
      Some({ rules: inherited_rules(location), })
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

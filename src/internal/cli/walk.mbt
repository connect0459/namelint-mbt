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
fn visit(
  path : String,
  excludes : Array[String],
  collected : Collected,
) -> Unit {
  let is_directory = @fs.is_dir(path) catch {
    @fs.IOError(message) => {
      collected.errors.push("\{path}: \{message}")
      return
    }
  }
  if is_directory {
    let names = @fs.read_dir(path) catch {
      @fs.IOError(message) => {
        collected.errors.push("\{path}: \{message}")
        return
      }
    }
    let sorted = names.to_owned()
    sorted.sort()
    for name in sorted {
      let child = join(path, name)
      if !is_excluded(name, excludes) && @fs.path_exists(child) {
        visit(child, excludes, collected)
      }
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
) -> Collected {
  let collected : Collected = { sources: [], errors: [], }
  for path in paths {
    visit(path, excludes, collected)
  }
  collected
}

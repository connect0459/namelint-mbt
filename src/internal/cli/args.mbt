///|
#derive(Eq, Debug)
pub(all) enum Format {
  Text
  Json
}

///|
pub struct Options {
  priv paths : Array[String]
  priv format : Format?
  priv config_path : String?
  priv vocabulary_path : String?
  priv excludes : Array[String]
  priv no_gitignore : Bool
  priv no_global_gitignore : Bool
  priv verbose : Bool
}

///|
pub fn Options::paths(self : Options) -> Array[String] {
  self.paths.copy()
}

///|
pub fn Options::format(self : Options) -> Format? {
  self.format
}

///|
pub fn Options::config_path(self : Options) -> String? {
  self.config_path
}

///|
pub fn Options::vocabulary_path(self : Options) -> String? {
  self.vocabulary_path
}

///|
pub fn Options::excludes(self : Options) -> Array[String] {
  self.excludes.copy()
}

///|
pub fn Options::no_gitignore(self : Options) -> Bool {
  self.no_gitignore
}

///|
pub fn Options::no_global_gitignore(self : Options) -> Bool {
  self.no_global_gitignore
}

///|
pub fn Options::verbose(self : Options) -> Bool {
  self.verbose
}

///|
pub enum Command {
  Help
  Run(Options)
}

///|
priv suberror CliError {
  CliError(String)
}

///|
fn parse_format(value : String) -> Format raise CliError {
  match value {
    "text" => Text
    "json" => Json
    _ => raise CliError("Unknown format `\{value}`; use text or json")
  }
}

///|
pub fn parse_args(args : Array[String]) -> Result[Command, String] {
  Ok(parse_command(args)) catch {
    CliError(message) => Err(message)
  }
}

///|
fn parse_command(args : Array[String]) -> Command raise CliError {
  let paths : Array[String] = []
  let excludes : Array[String] = []
  let mut format : Format? = None
  let mut config_path : String? = None
  let mut vocabulary_path : String? = None
  let mut flags_done = false
  let mut no_gitignore = false
  let mut no_global_gitignore = false
  let mut verbose = false
  let mut i = 1
  fn value_of(
    name : String,
    arg : String,
    index : Int32,
  ) -> (String, Int32) raise CliError {
    let prefix = name + "="
    if arg.has_prefix(prefix) {
      (arg[prefix.length():].to_owned(), index)
    } else if index < args.length() {
      (args[index], index + 1)
    } else {
      raise CliError("`\{name}` requires a value")
    }
  }

  while i < args.length() {
    let arg = args[i]
    i += 1
    if flags_done || !arg.has_prefix("-") {
      paths.push(arg)
    } else if arg == "--" {
      flags_done = true
    } else if arg == "-h" || arg == "--help" {
      return Help
    } else if arg == "--format" || arg.has_prefix("--format=") {
      let (value, next) = value_of("--format", arg, i)
      i = next
      format = Some(parse_format(value))
    } else if arg == "--no-gitignore" {
      no_gitignore = true
    } else if arg == "--no-global-gitignore" {
      no_global_gitignore = true
    } else if arg == "-v" || arg == "--verbose" {
      verbose = true
    } else if arg == "--config" || arg.has_prefix("--config=") {
      let (value, next) = value_of("--config", arg, i)
      i = next
      config_path = Some(value)
    } else if arg == "--vocabulary" || arg.has_prefix("--vocabulary=") {
      let (value, next) = value_of("--vocabulary", arg, i)
      i = next
      vocabulary_path = Some(value)
    } else if arg == "--exclude" || arg.has_prefix("--exclude=") {
      let (value, next) = value_of("--exclude", arg, i)
      i = next
      excludes.push(value)
    } else {
      raise CliError("Unknown option `\{arg}`")
    }
  }
  if paths.is_empty() {
    raise CliError("No paths given")
  }
  Run({
    paths,
    format,
    config_path,
    vocabulary_path,
    excludes,
    no_gitignore,
    no_global_gitignore,
    verbose,
  })
}

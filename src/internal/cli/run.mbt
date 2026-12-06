///|
let usage : String =
  #|Usage: namelint [options] <path>...
  #|
  #|Lints identifier names in Kotlin (.kt), Swift (.swift) and PHP (.php) files.
  #|Directories are searched recursively; hidden directories, vendor, build, Pods,
  #|node_modules, DerivedData and anything matched by .gitignore (including the
  #|global ignore file and .git/info/exclude) are skipped.
  #|
  #|Options:
  #|  --config <file>        JSON configuration (default: ./namelint.json if present)
  #|  --format <text|json>   Output format (default: text)
  #|  --vocabulary <file>    JSON vocabulary with synonyms and allowed terms
  #|                         (overrides the configuration's vocabulary)
  #|  --exclude <name>       Skip directories with this name (repeatable)
  #|  --no-gitignore         Do not skip files matched by .gitignore files
  #|  --no-global-gitignore  Ignore the global git ignore file and .git/info/exclude
  #|  -v, --verbose          List the ignore files that were read
  #|  -h, --help             Show this help
  #|
  #|Exit codes: 0 no errors, 1 error diagnostics, 2 usage or read failure.

///|
pub fn exit_code(
  diagnostics : Array[@rule.Diagnostic],
  errors : Array[String],
) -> Int32 {
  if count_errors(diagnostics) > 0 {
    1
  } else if !errors.is_empty() {
    2
  } else {
    0
  }
}

///|
let implicit_config : String = "namelint.json"

///|
fn read_text(path : String) -> String raise CliError {
  @fs.read_file_to_string(path) catch {
    @fs.IOError(message) => raise CliError("\{path}: \{message}")
  }
}

///|
fn load_vocabulary(path : String) -> @vocabulary.Vocabulary raise CliError {
  let text = read_text(path)
  @vocabulary.Vocabulary::parse(text) catch {
    Invalid(message) => raise CliError("\{path}: \{message}")
  }
}

///|
fn load_config(path : String?) -> (@config.Config, String) raise CliError {
  let file = match path {
    Some(file) => file
    None =>
      if @fs.path_exists(implicit_config) {
        implicit_config
      } else {
        return (@config.Config::empty(), implicit_config)
      }
  }
  let text = read_text(file)
  let config = @config.Config::parse(text) catch {
    Invalid(message) => raise CliError("\{file}: \{message}")
  }
  (config, file)
}

///|
pub fn resolve_relative(config_path : String, path : String) -> String {
  if is_absolute(slashed(path)) {
    return path
  }
  match slashed(config_path).rev_find("/") {
    Some(index) => slashed(config_path)[:index].to_owned() + "/" + path
    None => path
  }
}

///|
fn resolve_vocabulary(
  options : Options,
  config : @config.Config,
  config_path : String,
) -> @vocabulary.Vocabulary raise CliError {
  match options.vocabulary_path {
    Some(path) => load_vocabulary(path)
    None =>
      match config.vocabulary() {
        Some(inline) => inline
        None =>
          match config.vocabulary_path() {
            Some(path) => load_vocabulary(resolve_relative(config_path, path))
            None => @vocabulary.Vocabulary::empty()
          }
      }
  }
}

///|
fn resolve_format(options : Options, config : @config.Config) -> Format {
  match options.format {
    Some(format) => format
    None =>
      match config.format() {
        Some("json") => Json
        _ => Text
      }
  }
}

///|
pub fn run_to(args : Array[String], out : (String) -> Unit) -> Int32 {
  let options = match parse_args(args) {
    Ok(Help) => {
      out(usage)
      return 0
    }
    Ok(Run(options)) => options
    Err(message) => {
      out("namelint: \{message}")
      out(usage)
      return 2
    }
  }
  let (config, config_path) = load_config(options.config_path) catch {
    CliError(message) => {
      out("namelint: \{message}")
      return 2
    }
  }
  let vocabulary = resolve_vocabulary(options, config, config_path) catch {
    CliError(message) => {
      out("namelint: \{message}")
      return 2
    }
  }
  let collected = collect_sources(
    options.paths,
    config.exclude() + options.excludes,
    gitignore=!options.no_gitignore && config.gitignore().unwrap_or(true),
    global_gitignore=!options.no_global_gitignore &&
      config.global_gitignore().unwrap_or(true),
  )
  let (rules, base) = test_rules(config, config_path)
  let sources = collected.sources.map(fn(entry) {
    @lint.Source::new(entry.0, language_of(entry.0).unwrap(), entry.1).with_test(
      is_test_source(entry.0, rules, base),
    )
  })
  let diagnostics = @lint.lint_sources(
    sources,
    vocabulary~,
    severities=config.severities(),
  )
  match resolve_format(options, config) {
    Text =>
      out(
        format_text(
          diagnostics,
          collected.errors,
          ignore_files=if options.verbose { collected.ignore_files } else { [] },
        ),
      )
    Json =>
      out(
        format_json(
          diagnostics,
          collected.errors,
          ignore_files?=if options.verbose {
            Some(collected.ignore_files)
          } else {
            None
          },
        ),
      )
  }
  exit_code(diagnostics, collected.errors)
}

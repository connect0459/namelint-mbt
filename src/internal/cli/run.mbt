///|
let usage : String =
  #|Usage: namelint [options] <path>...
  #|
  #|Lints identifier names in Kotlin (.kt), Swift (.swift) and PHP (.php) files.
  #|Directories are searched recursively; hidden directories and vendor, build,
  #|Pods, node_modules and DerivedData are skipped.
  #|
  #|Options:
  #|  --format <text|json>   Output format (default: text)
  #|  --vocabulary <file>    JSON vocabulary with synonyms and allowed terms
  #|  --exclude <name>       Skip directories with this name (repeatable)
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
fn load_vocabulary(path : String?) -> @vocabulary.Vocabulary raise CliError {
  match path {
    None => @vocabulary.Vocabulary::empty()
    Some(file) => {
      let text = @fs.read_file_to_string(file) catch {
        @fs.IOError(message) => raise CliError("\{file}: \{message}")
      }
      @vocabulary.Vocabulary::parse(text) catch {
        Invalid(message) => raise CliError("\{file}: \{message}")
      }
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
  let vocabulary = load_vocabulary(options.vocabulary_path) catch {
    CliError(message) => {
      out("namelint: \{message}")
      return 2
    }
  }
  let collected = collect_sources(options.paths, options.excludes)
  let sources = collected.sources.map(fn(entry) {
    @lint.Source::new(entry.0, language_of(entry.0).unwrap(), entry.1)
  })
  let diagnostics = @lint.lint_sources(sources, vocabulary~)
  match options.format {
    Text => out(format_text(diagnostics, collected.errors))
    Json => out(format_json(diagnostics, collected.errors))
  }
  exit_code(diagnostics, collected.errors)
}

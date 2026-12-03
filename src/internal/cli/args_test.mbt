///|
fn parse(args : Array[String]) -> Result[@cli.Command, String] {
  @cli.parse_args(["namelint", ..args])
}

///|
fn options_of(args : Array[String]) -> @cli.Options {
  match parse(args) {
    Ok(Run(options)) => options
    _ => abort("expected options")
  }
}

///|
test "paths are collected with defaults for the other options" {
  let options = options_of(["src", "app"])
  assert_eq(options.paths(), ["src", "app"])
  assert_eq(options.format(), None)
  assert_eq(options.config_path(), None)
  assert_eq(options.vocabulary_path(), None)
  assert_eq(options.excludes(), [])
  assert_eq(options.no_gitignore(), false)
  assert_eq(options.no_global_gitignore(), false)
  assert_eq(options.verbose(), false)
}

///|
test "options accept both the equals and the separate-value spellings" {
  let options = options_of([
    "--format=json", "--vocabulary", "vocab.json", "--exclude=generated", "--exclude",
    "legacy", "src",
  ])
  assert_eq(options.format(), Some(Json))
  assert_eq(options.vocabulary_path(), Some("vocab.json"))
  assert_eq(options.excludes(), ["generated", "legacy"])
  assert_eq(options.paths(), ["src"])
  assert_eq(options_of(["--format", "text", "src"]).format(), Some(Text))
  assert_eq(
    options_of(["--config=c.json", "src"]).config_path(),
    Some("c.json"),
  )
  assert_eq(
    options_of(["--config", "d.json", "src"]).config_path(),
    Some("d.json"),
  )
  assert_eq(
    options_of(["--vocabulary=v.json", "src"]).vocabulary_path(),
    Some("v.json"),
  )
}

///|
test "everything after a double dash is a path" {
  assert_eq(options_of(["--", "--odd-name"]).paths(), ["--odd-name"])
}

///|
test "help is a command of its own" {
  assert_eq(parse(["--help"]) is Ok(Help), true)
  assert_eq(parse(["-h", "src"]) is Ok(Help), true)
}

///|
test "invalid invocations are rejected with a reason" {
  assert_eq(parse([]) is Err("No paths given"), true)
  assert_eq(
    parse(["--format=xml", "src"])
    is Err("Unknown format `xml`; use text or json"),
    true,
  )
  assert_eq(parse(["--bogus", "src"]) is Err("Unknown option `--bogus`"), true)
  assert_eq(parse(["--format"]) is Err("`--format` requires a value"), true)
  assert_eq(
    parse(["--vocabulary"]) is Err("`--vocabulary` requires a value"),
    true,
  )
  assert_eq(parse(["--exclude"]) is Err("`--exclude` requires a value"), true)
  assert_eq(parse(["--config"]) is Err("`--config` requires a value"), true)
}

///|
test "gitignore handling can be switched off" {
  assert_eq(options_of(["--no-gitignore", "src"]).no_gitignore(), true)
}

///|
test "global ignore files can be switched off and logging switched on" {
  let options = options_of(["--no-global-gitignore", "--verbose", "src"])
  assert_eq(options.no_global_gitignore(), true)
  assert_eq(options.verbose(), true)
  assert_eq(options_of(["-v", "src"]).verbose(), true)
}

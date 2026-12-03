///|
fn error_of(text : String) -> String {
  try {
    ignore(@config.Config::parse(text))
    "accepted"
  } catch {
    Invalid(message) => message
  }
}

///|
test "an empty object is the default configuration" {
  let config = @config.Config::parse("{}")
  assert_eq(config.format(), None)
  assert_eq(config.exclude(), [])
  assert_eq(config.vocabulary_path(), None)
  assert_eq(config.vocabulary() is None, true)
  let empty = @config.Config::empty()
  assert_eq(empty.format(), None)
}

///|
test "every section is read" {
  let config = @config.Config::parse(
    (
      #|{
      #|  "format": "json",
      #|  "exclude": ["generated", "legacy"],
      #|  "vocabulary": "vocab.json",
      #|  "rules": {"interface-suffix": "off", "abbreviation": "error"},
      #|  "languages": {"swift": {"rules": {"interface-suffix": "warn"}}}
      #|}
    ),
  )
  assert_eq(config.format(), Some("json"))
  assert_eq(config.exclude(), ["generated", "legacy"])
  assert_eq(config.vocabulary_path(), Some("vocab.json"))
  let kotlin = @lint.lint_kotlin(
    "interface IFoo\nval msg = 1",
    severities=config.severities(),
  )
  assert_eq(kotlin.map(fn(d) { d.rule_id() }), ["abbreviation"])
  assert_eq(kotlin[0].severity(), Error)
  let swift = @lint.lint_swift(
    "protocol FooProtocol {}",
    severities=config.severities(),
  )
  assert_eq(swift.map(fn(d) { d.rule_id() }), ["interface-suffix"])
}

///|
test "a vocabulary can be embedded inline" {
  let config = @config.Config::parse(
    "{\"vocabulary\": {\"acronyms\": [\"KYC\"]}}",
  )
  assert_eq(config.vocabulary_path(), None)
  assert_eq(config.vocabulary().unwrap().acronyms(), ["kyc"])
}

///|
test "invalid inline vocabularies are rejected with the vocabulary's reason" {
  assert_eq(
    error_of("{\"vocabulary\": {\"nope\": 1}}"),
    "Invalid `vocabulary`: Unknown key `nope`",
  )
  assert_eq(
    error_of("{\"vocabulary\": 3}"),
    "`vocabulary` must be a path or an object",
  )
}

///|
test "malformed documents and unknown keys are rejected" {
  assert_eq(error_of("{").has_prefix("Invalid JSON"), true)
  assert_eq(error_of("[]"), "The configuration must be a JSON object")
  assert_eq(error_of("{\"rule\": {}}"), "Unknown key `rule`")
}

///|
test "formats, excludes and rule severities are validated" {
  assert_eq(
    error_of("{\"format\": \"xml\"}"),
    "`format` must be \"text\" or \"json\"",
  )
  assert_eq(
    error_of("{\"exclude\": \"a\"}"),
    "`exclude` must be an array of strings",
  )
  assert_eq(
    error_of("{\"exclude\": [1]}"),
    "`exclude` must be an array of strings",
  )
  assert_eq(error_of("{\"rules\": []}"), "`rules` must be an object")
  assert_eq(
    error_of("{\"rules\": {\"nonsense\": \"off\"}}"),
    "Unknown rule `nonsense`",
  )
  assert_eq(
    error_of("{\"rules\": {\"synonym\": \"fatal\"}}"),
    "Severity of `synonym` must be error, warn or off",
  )
  assert_eq(
    error_of("{\"rules\": {\"synonym\": 1}}"),
    "Severity of `synonym` must be error, warn or off",
  )
}

///|
test "language overrides are validated" {
  assert_eq(error_of("{\"languages\": []}"), "`languages` must be an object")
  assert_eq(
    error_of("{\"languages\": {\"ruby\": {}}}"),
    "Unknown language `ruby`; use kotlin, swift or php",
  )
  assert_eq(
    error_of("{\"languages\": {\"php\": []}}"),
    "`languages.php` must be an object",
  )
  assert_eq(
    error_of("{\"languages\": {\"php\": {\"exclude\": []}}}"),
    "Unknown key `exclude` in `languages.php`",
  )
  assert_eq(
    error_of("{\"languages\": {\"php\": {\"rules\": {\"x\": \"off\"}}}}"),
    "Unknown rule `x`",
  )
}

///|
test "text format and the kotlin language key are accepted" {
  let config = @config.Config::parse(
    "{\"format\": \"text\", \"languages\": {\"kotlin\": {\"rules\": {\"abbreviation\": \"error\"}}}}",
  )
  assert_eq(config.format(), Some("text"))
  let diagnostics = @lint.lint_kotlin(
    "val msg = 1",
    severities=config.severities(),
  )
  assert_eq(diagnostics[0].severity(), Error)
  assert_eq(
    @lint.lint_swift("let msg = 1", severities=config.severities())[0].severity(),
    Warn,
  )
}

///|
test "gitignore handling can be configured" {
  assert_eq(@config.Config::parse("{}").gitignore(), None)
  assert_eq(
    @config.Config::parse("{\"gitignore\": false}").gitignore(),
    Some(false),
  )
  assert_eq(
    @config.Config::parse("{\"gitignore\": true}").gitignore(),
    Some(true),
  )
  assert_eq(
    error_of("{\"gitignore\": \"no\"}"),
    "`gitignore` must be true or false",
  )
}

///|
test "test path patterns can be configured" {
  assert_eq(@config.Config::parse("{}").tests(), [])
  assert_eq(
    @config.Config::parse("{\"tests\": [\"**/spec/**\", \"!legacy/tests/**\"]}").tests(),
    ["**/spec/**", "!legacy/tests/**"],
  )
}

///|
test "test path patterns must be non-empty single-line strings" {
  assert_eq(
    error_of("{\"tests\": \"spec\"}"),
    "`tests` must be an array of non-empty patterns",
  )
  assert_eq(
    error_of("{\"tests\": [1]}"),
    "`tests` must be an array of non-empty patterns",
  )
  assert_eq(
    error_of("{\"tests\": [\"\"]}"),
    "`tests` must be an array of non-empty patterns",
  )
  assert_eq(
    error_of("{\"tests\": [\"a\\nb\"]}"),
    "`tests` must be an array of non-empty patterns",
  )
}

///|
test "global ignore handling can be configured" {
  assert_eq(@config.Config::parse("{}").global_gitignore(), None)
  assert_eq(
    @config.Config::parse("{\"globalGitignore\": false}").global_gitignore(),
    Some(false),
  )
  assert_eq(
    @config.Config::parse("{\"globalGitignore\": true}").global_gitignore(),
    Some(true),
  )
  assert_eq(
    error_of("{\"globalGitignore\": 1}"),
    "`globalGitignore` must be true or false",
  )
}

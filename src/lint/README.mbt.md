# lint

Entry points that connect scanners, rules and the project vocabulary.

| Item | Description |
| :--- | :--- |
| `lint_kotlin(source, vocabulary?, severities?, rules?)` / `lint_swift` / `lint_php` | Scan one source in that language and run the rules |
| `lint_sources(sources, vocabulary?, severities?, rules?)` | Lint many `Source`s; sources of one language are checked together, so consistency rules work across files |
| `Source::new(path, language, text)` | A source text with the path reported in diagnostics |
| `default_rules(language, vocabulary?, severities?)` | Every built-in rule at `Warn` unless overridden, tuned by the vocabulary; PHP has `interface-suffix` off because the `Interface` suffix is its convention (switch it on through `Severities`), and Swift skips parameters in `boolean-prefix` because framework signatures dictate their names |
| `is_test_path(path)` | Whether a path is test code: a directory named `test`, `tests`, `Test`, `Tests`, `androidTest` or ending in `Tests`, or a file name ending in `Test` / `Tests` (`Source::new` applies it; `Source::with_test` overrides it) |
| `Severities::new(global?, by_language?)` | Per-rule severity (`Error` / `Warn` / `Off`); a language entry beats the global one, which beats the rule's default |
| `rule_ids()` | Ids of the built-in rules, in default order |
| `Language` | `Kotlin`, `Swift`, `Php` |

`rules` replaces the default rule set for every language, and `severities` is then ignored. Reading files and parsing the vocabulary JSON (see the `vocabulary` package) are the caller's job.

In test code `default_rules` stops checking parameters for `boolean-prefix` and `single-letter-name` (data-provider flags such as `expected`, sort callbacks such as `a` / `b`); every other rule applies unchanged.

## Examples

Lint one source with the default rules:

```mbt check
///|
test {
  let diagnostics = @lint.lint_kotlin("val msg = \"hello\"")
  assert_eq(diagnostics.map(fn(d) { d.rule_id() }), ["abbreviation"])
  assert_eq(diagnostics[0].name(), "msg")
  assert_eq(diagnostics[0].line(), 1)
  assert_true(diagnostics[0].severity() == Warn)
}
```

Lint several files with project severities and vocabulary:

```mbt check
///|
test {
  let sources = [
    @lint.Source::new("src/Mail.kt", Kotlin, "val msg = 1"),
    @lint.Source::new("src/User.kt", Kotlin, "fun removeUser() {}"),
  ]
  let diagnostics = @lint.lint_sources(
    sources,
    vocabulary=@vocabulary.Vocabulary::parse(
      "{ \"synonyms\": [{ \"canonical\": \"delete\", \"aliases\": [\"remove\"] }] }",
    ),
    severities=@lint.Severities::new(global=[("abbreviation", Error)]),
  )
  assert_eq(diagnostics.map(fn(d) { d.file() }), ["src/Mail.kt", "src/User.kt"])
  assert_eq(diagnostics.map(fn(d) { d.rule_id() }), ["abbreviation", "synonym"])
  assert_true(diagnostics[0].severity() == Error)
}
```

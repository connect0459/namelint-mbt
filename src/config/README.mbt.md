# config

The `namelint.json` configuration file, parsed from a JSON string. Reading the file is the caller's job.

```json
{
  "format": "json",
  "exclude": ["generated"],
  "vocabulary": "vocabulary.json",
  "rules": { "abbreviation": "error", "interface-suffix": "off" },
  "languages": { "swift": { "rules": { "interface-suffix": "warn" } } }
}
```

| Key | Meaning |
| :--- | :--- |
| `format` | Default output format, `text` or `json` |
| `exclude` | Directory names skipped while walking |
| `tests` | `.gitignore`-style patterns, relative to the configuration file's directory, that add test code to the built-in rules (`test` / `tests` / `Tests` / `androidTest` / `…Tests` directories, `…Test` / `…Tests` files); a `!` pattern removes code from them. Test code gets relaxed parameter rules |
| `globalGitignore` | `false` to skip the global git ignore file and `.git/info/exclude` (default `true`; `--no-global-gitignore` does the same) |
| `gitignore` | `false` to stop honouring `.gitignore` files (default `true`; `--no-gitignore` does the same) |
| `vocabulary` | A path to a vocabulary file, or the vocabulary object itself (see the `vocabulary` package) |
| `rules` | Severity per rule id: `error`, `warn` or `off` |
| `languages` | Per-language `rules` that beat the global ones (`kotlin`, `swift`, `php`) |

All keys are optional. Unknown keys, unknown rule ids and unknown languages are errors so that typos do not silently disable a rule. `Config::parse` raises `ConfigError` with a message.

## Examples

Parse a configuration and read the settings back. An absent key is `None` or empty:

```mbt check
///|
test {
  let config = @config.Config::parse(
    (
      #|{
      #|  "format": "json",
      #|  "exclude": ["generated"],
      #|  "vocabulary": "vocabulary.json",
      #|  "rules": { "abbreviation": "error" }
      #|}
    ),
  )
  assert_true(config.format() is Some("json"))
  assert_eq(config.exclude(), ["generated"])
  assert_true(config.vocabulary_path() is Some("vocabulary.json"))
  assert_true(config.gitignore() is None)
}
```

A typo is an error rather than a silently ignored setting:

```mbt check
///|
test {
  try
    @config.Config::parse("{ \"rules\": { \"abreviation\": \"off\" } }")
  catch {
    Invalid(message) => assert_eq(message, "Unknown rule `abreviation`")
  } noraise {
    _ => fail("expected an unknown rule error")
  }
}
```

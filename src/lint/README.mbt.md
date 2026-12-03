# lint

Entry points that connect scanners, rules and the project vocabulary.

| Item | Description |
| :--- | :--- |
| `lint_kotlin(source, vocabulary?, rules?)` / `lint_swift` / `lint_php` | Scan one source in that language and run the rules |
| `lint_sources(sources, vocabulary?, rules?)` | Lint many `Source`s; sources of one language are checked together, so consistency rules work across files |
| `Source::new(path, language, text)` | A source text with the path reported in diagnostics |
| `default_rules(language, vocabulary?, severities?)` | Every built-in rule at `Warn` unless overridden, tuned by the vocabulary; PHP has `interface-suffix` off because the `Interface` suffix is its convention (switch it on through `Severities`), and Swift skips parameters in `boolean-prefix` because framework signatures dictate their names |
| `is_test_path(path)` | Whether a path is test code: a directory named `test`, `tests`, `Test`, `Tests`, `androidTest` or ending in `Tests`, or a file name ending in `Test` / `Tests` (`Source::new` applies it; `Source::with_test` overrides it) |
| `Severities::new(global?, by_language?)` | Per-rule severity (`Error` / `Warn` / `Off`); a language entry beats the global one, which beats the rule's default |
| `rule_ids()` | Ids of the built-in rules, in default order |
| `Language` | `Kotlin`, `Swift`, `Php` |

`rules` replaces the default rule set for every language. Reading files and parsing the vocabulary JSON (see the `vocabulary` package) are the caller's job.

In test code `default_rules` stops checking parameters for `boolean-prefix` and `single-letter-name` (data-provider flags such as `expected`, sort callbacks such as `a` / `b`); every other rule applies unchanged.

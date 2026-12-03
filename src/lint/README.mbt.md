# lint

Entry points that connect scanners and rules.

| Item | Description |
| :--- | :--- |
| `lint_kotlin(source, rules?)` / `lint_swift` / `lint_php` | Scan source in that language and run the rules |
| `default_rules(language)` | Every built-in rule at `Warn`; PHP omits `interface-suffix` because the `Interface` suffix is its convention |
| `Language` | `Kotlin`, `Swift`, `Php` |

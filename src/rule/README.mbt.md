# rule

Rule abstraction and diagnostics.

| Item | Description |
| :--- | :--- |
| `Rule` | Trait: `id()` and `check(declaration)` returning a message when violated |
| `Configured::new(rule, severity)` | A rule paired with its project severity |
| `Severity` | `Error`, `Warn`, `Off`; `Off` rules are never run |
| `Diagnostic` | `rule_id()`, `severity()`, `message()`, `name()`, `line()`, `column()` |
| `run(declarations, configured)` | Applies every enabled rule to every declaration |
| `SingleLetterName::new(allowed?)` | Reports one-letter names except those in `allowed`; `_` is never reported |

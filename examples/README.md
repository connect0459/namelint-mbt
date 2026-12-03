# Examples

Small, self-contained projects that show `namelint` at work. Each one has sources with deliberate naming problems, a `namelint.json`, a `vocabulary.json`, and a README with the real output.

| Example | Shows |
| :--- | :--- |
| [`kotlin/`](kotlin) | `exclude`, `tests`, rule severities, and a vocabulary with a narrowed synonym group |
| [`swift/`](swift) | A per-language rule override, extra acronyms, and Swift-specific behaviour |
| [`php/`](php) | Switching on `interface-suffix` for PHP, allowed abbreviations, and test code |

Run one with the built tool, from its directory:

```sh
cd examples/kotlin
namelint src
```

The tests keep these examples honest: they run each example and compare the diagnostics, so a change to a rule or a default that alters the output fails the build until the example is updated.

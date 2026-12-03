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
| `gitignore` | `false` to stop honouring `.gitignore` files (default `true`; `--no-gitignore` does the same) |
| `vocabulary` | A path to a vocabulary file, or the vocabulary object itself (see the `vocabulary` package) |
| `rules` | Severity per rule id: `error`, `warn` or `off` |
| `languages` | Per-language `rules` that beat the global ones (`kotlin`, `swift`, `php`) |

All keys are optional. Unknown keys, unknown rule ids and unknown languages are errors so that typos do not silently disable a rule. `Config::parse` raises `ConfigError` with a message.

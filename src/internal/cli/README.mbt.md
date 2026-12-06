# cli

Command-line logic behind the `namelint` executable (`src/cmd/namelint`); the executable only wires arguments and standard output.

| Item | Description |
| :--- | :--- |
| `parse_args(args)` | `Run(Options)` or `Help`, or an error message |
| `resolve_relative(config_path, path)` | A vocabulary path in a configuration file is relative to that file |
| `collect_sources(paths, excludes, gitignore?)` | Walks directories in alphabetical name order and reads `.kt`, `.swift` and `.php` files, honouring `.gitignore` files, the global git ignore file and `.git/info/exclude`; unreadable paths are collected, not fatal |
| `format_text` / `format_json` | Text lines with a summary, or one JSON document (`diagnostics`, `summary`, `errors`, and `ignore_files` with `--verbose`) |
| `exit_code(diagnostics, errors)` | `1` if any error diagnostic, `2` if a path could not be read, else `0` |
| `is_test_source(path, rules, base)` | Built-in test-code rules plus the configured `tests` patterns, applied to the path relative to the configuration file's directory |
| `run_to(args, out)` | The whole run with output sent to `out` |

Configuration comes from `--config FILE`, or `./namelint.json` when it exists (no upward search). Command-line `--format` and `--vocabulary` replace the configured values; `--exclude` adds to the configured excludes. A configuration problem is a usage error (exit code 2).

Hidden directories and `vendor`, `build`, `Pods`, `node_modules`, `DerivedData` are skipped while walking, as is anything matched by a `.gitignore` (the files from the repository root, the first ancestor of the scanned path containing `.git`, down to the scanned path, plus those found while walking; the global ignore file (`$XDG_CONFIG_HOME/git/ignore`, else `$HOME/.config/git/ignore`, else `$USERPROFILE/.config/git/ignore`, never `core.excludesFile`) and the repository's `.git/info/exclude` are read too, with the lowest precedence, and only inside a repository; `--no-global-gitignore` or `"globalGitignore": false` skips these two, and `--no-gitignore` or `"gitignore": false` turns everything off). A file named explicitly is always read.

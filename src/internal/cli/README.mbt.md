# cli

Command-line logic behind the `namelint` executable (`src/cmd/namelint`); the executable only wires arguments and standard output.

| Item | Description |
| :--- | :--- |
| `parse_args(args)` | `Run(Options)` or `Help`, or an error message |
| `collect_sources(paths, excludes)` | Walks directories in name order and reads `.kt`, `.swift` and `.php` files; unreadable paths are collected, not fatal |
| `format_text` / `format_json` | Text lines with a summary, or one JSON document (`diagnostics`, `summary`, `errors`) |
| `exit_code(diagnostics, errors)` | `1` if any error diagnostic, `2` if a path could not be read, else `0` |
| `run_to(args, out)` | The whole run with output sent to `out` |

Hidden directories and `vendor`, `build`, `Pods`, `node_modules`, `DerivedData` are skipped while walking; a file named explicitly is always read.

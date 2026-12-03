# declaration

Language-independent record of a declared name: its `Identifier`, `Kind`, 1-based line and column, and the explicit type annotation when the source has one.

| Item | Description |
| :--- | :--- |
| `Declaration::new(name, kind, line, column, type_annotation?)` | Constructor |
| `name()` / `kind()` / `line()` / `column()` / `type_annotation()` / `file()` | Accessors |
| `with_file(path)` | Copy attributed to a source file (scanners leave it empty) |
| `with_test(flag)` / `in_test()` | Whether the declaration lives in test code |
| `Kind` | `Variable`, `Function`, `Class`, `Object`, `Interface`, `Parameter` |

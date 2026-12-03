# swift

Declaration scanner for Swift source. It tokenizes the source (skipping comments and string literals) and collects declared names; it is not a parser.

| Item | Description |
| :--- | :--- |
| `scan(source)` | Returns declarations in source order |

Collected: `let` / `var` (including tuple patterns and optional bindings), `func` (with return type), `init` parameters, `class` / `actor` (as `Class`), `struct`, `enum`, `protocol`, enum cases, and `typealias`. For parameters the internal name is the declared name (`from source:` yields `source`). `Bool` annotations are normalized to `Boolean`.

Not collected yet: closure parameters, `for` and `catch` bindings, `associatedtype`, `subscript`, operator functions.

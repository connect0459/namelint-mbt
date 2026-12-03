# kotlin

Declaration scanner for Kotlin source. It tokenizes the source (skipping comments, string and character literals) and collects declared names; it is not a parser.

| Item | Description |
| :--- | :--- |
| `scan(source)` | Returns declarations in source order |

Collected: `val` / `var` (including extension properties and destructuring), `fun` (with return type), `class`, `object`, `interface`, and function / primary-constructor parameters with their type annotations.

Not collected yet: lambda parameters, `for` and `catch` variables, type parameters.

# php

Declaration scanner for PHP source. It tokenizes the source (skipping inline HTML, comments, strings and heredocs) and collects declared names; it is not a parser.

| Item | Description |
| :--- | :--- |
| `scan(source)` | Returns declarations in source order |

Collected: `class`, `interface`, `trait`, `enum` and enum cases, functions and methods with their return type, parameters (including promoted constructor parameters and closure / arrow function parameters) with the type written before the name, properties directly in a class body, and `const`. Names are reported without the `$` sigil. `bool` annotations (including `?bool` and `bool|null`) are normalized to `Boolean`.

Not collected: local variables, `foreach` / `catch` variables, `global` and `static` variables inside functions, `define()` constants.

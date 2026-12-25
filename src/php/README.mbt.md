# php

Declaration scanner for PHP source. It tokenizes the source (skipping inline HTML, comments, strings and heredocs) and collects declared names; it is not a parser.

| Item | Description |
| :--- | :--- |
| `scan(source)` | Returns declarations in source order |

Collected: `class`, `interface`, `trait`, `enum` and enum cases, functions and methods with their return type, parameters (including promoted constructor parameters and closure / arrow function parameters) with the type written before the name, properties directly in a class body, and `const`. Names are reported without the `$` sigil. `bool` annotations (including `?bool` and `bool|null`) are normalized to `Boolean`.

Not collected: local variables, `foreach` / `catch` variables, `global` and `static` variables inside functions, `define()` constants.

## Examples

Scan a source and read the declarations in order. The `$` sigil is dropped and `bool` is reported as `Boolean`:

```mbt check
///|
test {
  let declarations = @php.scan("<?php function isReady(?bool $retry): bool {}")
  assert_eq(declarations.map(fn(d) { d.name().raw() }), ["isReady", "retry"])
  assert_true(declarations[0].kind() is Function)
  assert_true(declarations[1].type_annotation() is Some("Boolean?"))
}
```

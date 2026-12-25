# kotlin

Declaration scanner for Kotlin source. It tokenizes the source (skipping comments, string and character literals) and collects declared names; it is not a parser.

| Item | Description |
| :--- | :--- |
| `scan(source)` | Returns declarations in source order |

Collected: `val` / `var` (including extension properties and destructuring), `fun` (with return type), `class`, `object`, `interface`, and function / primary-constructor parameters with their type annotations.

Not collected yet: lambda parameters, `for` and `catch` variables, type parameters.

## Examples

Scan a source and read the declarations in order:

```mbt check
///|
test {
  let declarations = @kotlin.scan("class User(val name: String)")
  assert_eq(declarations.map(fn(d) { d.name().raw() }), ["User", "name"])
  assert_true(declarations[0].kind() is Class)
  assert_true(declarations[1].type_annotation() is Some("String"))
}
```

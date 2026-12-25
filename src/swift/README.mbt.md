# swift

Declaration scanner for Swift source. It tokenizes the source (skipping comments and string literals) and collects declared names; it is not a parser.

| Item | Description |
| :--- | :--- |
| `scan(source)` | Returns declarations in source order |

Collected: `let` / `var` (including tuple patterns and optional bindings), `func` (with return type), `init` parameters, `class` / `actor` (as `Class`), `struct`, `enum`, `protocol`, enum cases, and `typealias`. For parameters the internal name is the declared name (`from source:` yields `source`). `Bool` annotations are normalized to `Boolean`.

Not collected yet: closure parameters, `for` and `catch` bindings, `associatedtype`, `subscript`, operator functions.

## Examples

Scan a source and read the declarations in order. `Bool` is reported as `Boolean`:

```mbt check
///|
test {
  let declarations = @swift.scan("func load(from source: String) -> Bool {}")
  assert_eq(declarations.map(fn(d) { d.name().raw() }), ["load", "source"])
  assert_true(declarations[0].kind() is Function)
  assert_true(declarations[0].type_annotation() is Some("Boolean"))
  assert_true(declarations[1].kind() is Parameter)
}
```

# declaration

Language-independent record of a declared name: its `Identifier`, `Kind`, 1-based line and column, and the explicit type annotation when the source has one.

| Item | Description |
| :--- | :--- |
| `Declaration::new(name, kind, line, column, type_annotation?)` | Constructor |
| `name()` / `kind()` / `line()` / `column()` / `type_annotation()` / `file()` | Accessors |
| `with_file(path)` | Copy attributed to a source file (scanners leave it empty) |
| `with_test(flag)` / `in_test()` | Whether the declaration lives in test code |
| `Kind` | `Variable`, `Function`, `Class`, `Object`, `Interface`, `Parameter`, `Struct`, `Enum`, `EnumCase`, `Protocol`, `Trait`, `Constant`, `TypeAlias` |

## Examples

Build a declaration and attribute it to a file:

```mbt check
///|
test {
  let declaration = @declaration.Declaration::new(
    "userName",
    Variable,
    3,
    5,
    type_annotation="String",
  )
  let located = declaration.with_file("src/User.kt")
  assert_eq(located.name().words(), ["user", "Name"])
  assert_true(located.kind() == Variable)
  assert_eq(located.line(), 3)
  assert_eq(located.column(), 5)
  assert_true(located.type_annotation() is Some("String"))
  assert_eq(located.file(), "src/User.kt")
  assert_eq(declaration.file(), "")
}
```

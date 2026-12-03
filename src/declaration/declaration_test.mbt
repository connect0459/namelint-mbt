///|
test "a declaration starts without a file and can be attributed to one" {
  let declaration = @declaration.Declaration::new("x", Variable, 1, 5)
  assert_eq(declaration.file(), "")
  let attributed = declaration.with_file("src/Main.kt")
  assert_eq(attributed.file(), "src/Main.kt")
  assert_eq(attributed.name().raw(), "x")
  assert_eq(attributed.line(), 1)
  assert_eq(declaration.file(), "")
}

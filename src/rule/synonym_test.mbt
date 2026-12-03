///|
fn groups() -> Array[(String, Array[String])] {
  [("delete", ["remove", "erase"]), ("start", ["begin"])]
}

///|
test "aliases are reported with the canonical word" {
  let rule = @rule.Synonym::new(groups())
  assert_eq(
    violations(rule, [
      declaration_named("removeUser", kind=Function),
      declaration_named("BEGIN_AT"),
    ]),
    [
      "removeUser: `remove` is not the project's word for this concept; use `delete`",
      "BEGIN_AT: `BEGIN` is not the project's word for this concept; use `start`",
    ],
  )
}

///|
test "every alias in one name is reported" {
  let rule = @rule.Synonym::new(groups())
  assert_eq(violations(rule, [declaration_named("eraseOrRemove")]), [
    "eraseOrRemove: `erase` is not the project's word for this concept; use `delete`, `Remove` is not the project's word for this concept; use `delete`",
  ])
}

///|
test "canonical words and unrelated words are accepted" {
  let rule = @rule.Synonym::new(groups())
  assert_eq(
    violations(rule, [
      declaration_named("deleteUser", kind=Function),
      declaration_named("removed"),
    ]),
    [],
  )
}

///|
test "an empty vocabulary reports nothing" {
  let rule = @rule.Synonym::new([])
  assert_eq(violations(rule, [declaration_named("removeUser")]), [])
}

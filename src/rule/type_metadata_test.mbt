///|
test "type names at the end of a variable name are reported" {
  let rule = @rule.TypeMetadata::new()
  assert_eq(
    violations(rule, [
      declaration_named("firstNameString"),
      declaration_named("person_list"),
      declaration_named("idToUserMap", kind=Parameter),
    ]),
    [
      "firstNameString: Type name `String` at the end of the name is already known from the declared type",
      "person_list: Type name `list` at the end of the name is already known from the declared type",
      "idToUserMap: Type name `Map` at the end of the name is already known from the declared type",
    ],
  )
}

///|
test "names that are only a type word or have no type word are accepted" {
  let rule = @rule.TypeMetadata::new()
  assert_eq(
    violations(rule, [
      declaration_named("list"),
      declaration_named("people"),
      declaration_named("listing"),
    ]),
    [],
  )
}

///|
test "functions and classes may end with a type word" {
  let rule = @rule.TypeMetadata::new()
  assert_eq(
    violations(rule, [
      declaration_named("toList", kind=Function),
      declaration_named("NameList", kind=Class),
    ]),
    [],
  )
}

///|
test "callers can supply their own type words" {
  let rule = @rule.TypeMetadata::new(type_words=["dto"])
  assert_eq(violations(rule, [declaration_named("userDto")]), [
    "userDto: Type name `Dto` at the end of the name is already known from the declared type",
  ])
  assert_eq(violations(rule, [declaration_named("userList")]), [])
}

///|
test "SCREAMING_SNAKE_CASE constants may end with a type word" {
  let rule = @rule.TypeMetadata::new()
  assert_eq(
    violations(rule, [
      declaration_named("TEST_HASH_KEY_INVALID_LONG"),
      declaration_named("MAX_RETRY_COUNT_INT"),
    ]),
    [],
  )
}

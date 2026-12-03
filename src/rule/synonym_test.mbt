///|
fn groups() -> Array[@rule.SynonymGroup] {
  [
    @rule.SynonymGroup::new("delete", ["remove", "erase"]),
    @rule.SynonymGroup::new("start", ["begin"]),
  ]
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

///|
test "a group limited to functions ignores other kinds" {
  let rule = @rule.Synonym::new([
    @rule.SynonymGroup::new("show", ["display"], kinds=["function"]),
  ])
  assert_eq(
    violations(rule, [
      declaration_named("displayOrder"),
      declaration_named("displayOrder", kind=Parameter),
      declaration_named("displayList", kind=Function),
    ]),
    [
      "displayList: `display` is not the project's word for this concept; use `show`",
    ],
  )
}

///|
test "kind categories cover every declaration kind" {
  let rule = @rule.Synonym::new([
    @rule.SynonymGroup::new("a", ["b"], kinds=["type"]),
    @rule.SynonymGroup::new("c", ["d"], kinds=["constant"]),
  ])
  let names = fn(word : String, kind : @declaration.Kind) {
    violations(rule, [declaration_named(word, kind~)]).length()
  }
  let types : Array[@declaration.Kind] = [
    Class,
    Object,
    Interface,
    Struct,
    Enum,
    Protocol,
    Trait,
    TypeAlias,
  ]
  for kind in types {
    assert_eq(names("b", kind), 1)
    assert_eq(names("d", kind), 0)
  }
  let constants : Array[@declaration.Kind] = [Constant, EnumCase]
  for kind in constants {
    assert_eq(names("d", kind), 1)
    assert_eq(names("b", kind), 0)
  }
  let others : Array[@declaration.Kind] = [Variable, Function, Parameter]
  for kind in others {
    assert_eq(names("b", kind), 0)
    assert_eq(names("d", kind), 0)
  }
}

///|
test "variable and parameter categories are matched by their kinds" {
  let rule = @rule.Synonym::new([
    @rule.SynonymGroup::new("a", ["b"], kinds=["variable", "parameter"]),
  ])
  assert_eq(violations(rule, [declaration_named("b")]).length(), 1)
  assert_eq(
    violations(rule, [declaration_named("b", kind=Parameter)]).length(),
    1,
  )
  assert_eq(
    violations(rule, [declaration_named("b", kind=Function)]).length(),
    0,
  )
}

///|
test "a first-word group only matches the leading word of a name" {
  let rule = @rule.Synonym::new([
    @rule.SynonymGroup::new("delete", ["remove"], first_word_only=true),
  ])
  assert_eq(
    violations(rule, [
      declaration_named("removeUser", kind=Function),
      declaration_named("userRemove", kind=Function),
      declaration_named("REMOVE_USER"),
      declaration_named("remove"),
    ]).map(fn(line) { line.split(":").next().unwrap().to_owned() }),
    ["removeUser", "REMOVE_USER", "remove"],
  )
}

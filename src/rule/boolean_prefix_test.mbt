///|
test "Boolean variables without a predicate prefix are reported" {
  let rule = @rule.BooleanPrefix::new()
  assert_eq(
    violations(rule, [
      declaration_named("status", type_annotation="Boolean"),
      declaration_named("enabled", kind=Parameter, type_annotation="Boolean?"),
    ]),
    [
      "status: Boolean name should start with one of is, has, can, should, was, will, does, did, are, have",
      "enabled: Boolean name should start with one of is, has, can, should, was, will, does, did, are, have",
    ],
  )
}

///|
test "Boolean names with a predicate prefix are accepted in every casing style" {
  let rule = @rule.BooleanPrefix::new()
  assert_eq(
    violations(rule, [
      declaration_named("isReady", type_annotation="Boolean"),
      declaration_named("has_children", type_annotation="Boolean"),
      declaration_named("CAN_RETRY", type_annotation="Boolean"),
    ]),
    [],
  )
}

///|
test "declarations that are not Boolean are not checked" {
  let rule = @rule.BooleanPrefix::new()
  assert_eq(
    violations(rule, [
      declaration_named("status", type_annotation="String"),
      declaration_named("status"),
    ]),
    [],
  )
}

///|
test "functions returning Boolean may be verbs" {
  let rule = @rule.BooleanPrefix::new()
  assert_eq(
    violations(rule, [
      declaration_named("contains", kind=Function, type_annotation="Boolean"),
    ]),
    [],
  )
}

///|
test "callers can supply their own prefixes" {
  let rule = @rule.BooleanPrefix::new(prefixes=["is"])
  assert_eq(
    violations(rule, [declaration_named("hasItems", type_annotation="Boolean")]),
    ["hasItems: Boolean name should start with one of is"],
  )
}

///|
test "extra prefixes extend the built-in ones" {
  let rule = @rule.BooleanPrefix::new(extra=["Use"])
  assert_eq(
    violations(rule, [
      declaration_named("useCache", type_annotation="Boolean"),
      declaration_named("isReady", type_annotation="Boolean"),
      declaration_named("cache", type_annotation="Boolean"),
    ]),
    [
      "cache: Boolean name should start with one of is, has, can, should, was, will, does, did, are, have, use",
    ],
  )
}

///|
test "parameters can be exempted while variables are still checked" {
  let rule = @rule.BooleanPrefix::new(parameters=false)
  assert_eq(
    violations(rule, [
      declaration_named("animated", kind=Parameter, type_annotation="Boolean"),
      declaration_named("animated", type_annotation="Boolean"),
    ]),
    [
      "animated: Boolean name should start with one of is, has, can, should, was, will, does, did, are, have",
    ],
  )
}

///|
test "Boolean parameters in test code can be exempted" {
  let rule = @rule.BooleanPrefix::new(test_parameters=false)
  assert_eq(
    violations(rule, [
      declaration_named("expected", kind=Parameter, type_annotation="Boolean").with_test(
        true,
      ),
      declaration_named("expected", type_annotation="Boolean").with_test(true),
      declaration_named("expected", kind=Parameter, type_annotation="Boolean"),
    ]).length(),
    2,
  )
}

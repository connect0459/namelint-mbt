///|
test "an Interface suffix on an interface is reported" {
  let rule = @rule.InterfaceSuffix::new()
  assert_eq(
    violations(rule, [declaration_named("ComparisonInterface", kind=Interface)]),
    [
      "ComparisonInterface: Interface name should not carry an `Interface` suffix",
    ],
  )
}

///|
test "an I prefix on an interface is reported" {
  let rule = @rule.InterfaceSuffix::new()
  assert_eq(violations(rule, [declaration_named("IParser", kind=Interface)]), [
    "IParser: Interface name should not carry an `I` prefix",
  ])
}

///|
test "descriptive interface names are accepted" {
  let rule = @rule.InterfaceSuffix::new()
  assert_eq(
    violations(rule, [
      declaration_named("Parser", kind=Interface),
      declaration_named("Runnable", kind=Interface),
      declaration_named("IOStream", kind=Interface),
      declaration_named("Item", kind=Interface),
      declaration_named("I", kind=Interface),
    ]),
    [],
  )
}

///|
test "only interfaces are checked" {
  let rule = @rule.InterfaceSuffix::new()
  assert_eq(
    violations(rule, [
      declaration_named("ParserInterface", kind=Class),
      declaration_named("IParser"),
    ]),
    [],
  )
}

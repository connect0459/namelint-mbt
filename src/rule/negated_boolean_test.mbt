///|
test "negated Boolean names are reported" {
  let rule = @rule.NegatedBoolean::new()
  assert_eq(
    violations(rule, [
      declaration_named("isNotEmpty", type_annotation="Boolean"),
      declaration_named("is_invalid", type_annotation="Boolean"),
      declaration_named(
        "disableCache",
        kind=Parameter,
        type_annotation="Boolean",
      ),
    ]),
    [
      "isNotEmpty: Boolean name contains the negation `Not`; prefer a positive form",
      "is_invalid: Boolean name contains the negation `invalid`; prefer a positive form",
      "disableCache: Boolean name contains the negation `disable`; prefer a positive form",
    ],
  )
}

///|
test "Boolean-returning functions are checked for negation too" {
  let rule = @rule.NegatedBoolean::new()
  assert_eq(
    violations(rule, [
      declaration_named(
        "isUnavailable",
        kind=Function,
        type_annotation="Boolean",
      ),
    ]),
    [
      "isUnavailable: Boolean name contains the negation `Unavailable`; prefer a positive form",
    ],
  )
}

///|
test "positive Boolean names are accepted" {
  let rule = @rule.NegatedBoolean::new()
  assert_eq(
    violations(rule, [
      declaration_named("isValid", type_annotation="Boolean"),
      declaration_named("hasNotes", type_annotation="Boolean"),
    ]),
    [],
  )
}

///|
test "non-Boolean declarations are not checked" {
  let rule = @rule.NegatedBoolean::new()
  assert_eq(
    violations(rule, [
      declaration_named("notFoundMessage", type_annotation="String"),
      declaration_named("notFoundMessage", kind=Function),
    ]),
    [],
  )
}

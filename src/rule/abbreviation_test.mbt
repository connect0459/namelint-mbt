///|
test "abbreviated words are reported with their full form" {
  let rule = @rule.Abbreviation::new()
  assert_eq(violations(rule, [declaration_named("org")]), [
    "org: Abbreviation `org` should be spelled out as `organization`",
  ])
}

///|
test "abbreviations inside compound names are found in any casing style" {
  let rule = @rule.Abbreviation::new()
  assert_eq(
    violations(rule, [
      declaration_named("userMsg"),
      declaration_named("ERR_MSG"),
      declaration_named("BtnLabel", kind=Class),
    ]),
    [
      "userMsg: Abbreviation `Msg` should be spelled out as `message`", "ERR_MSG: Abbreviation `ERR` should be spelled out as `error`, Abbreviation `MSG` should be spelled out as `message`",
      "BtnLabel: Abbreviation `Btn` should be spelled out as `button`",
    ],
  )
}

///|
test "widely known abbreviations are accepted" {
  let rule = @rule.Abbreviation::new()
  assert_eq(
    violations(rule, [
      declaration_named("url"),
      declaration_named("userId"),
      declaration_named("HttpClient", kind=Class),
    ]),
    [],
  )
}

///|
test "names made of full words are accepted" {
  let rule = @rule.Abbreviation::new()
  assert_eq(violations(rule, [declaration_named("organization")]), [])
}

///|
test "callers can extend the abbreviation dictionary" {
  let rule = @rule.Abbreviation::new(extra=[("ap", "accountsPayable")])
  assert_eq(violations(rule, [declaration_named("apTotal")]), [
    "apTotal: Abbreviation `ap` should be spelled out as `accountsPayable`",
  ])
}

///|
test "allowed abbreviations are accepted even when the dictionary knows them" {
  let rule = @rule.Abbreviation::new(allowed=["Msg"])
  assert_eq(violations(rule, [declaration_named("msg")]), [])
  assert_eq(violations(rule, [declaration_named("org")]), [
    "org: Abbreviation `org` should be spelled out as `organization`",
  ])
}

///|
test "an allowed abbreviation overrides an extra dictionary entry" {
  let rule = @rule.Abbreviation::new(extra=[("ap", "accountsPayable")], allowed=[
    "ap",
  ])
  assert_eq(violations(rule, [declaration_named("ap")]), [])
}

///|
test "ambiguous or widely known abbreviations are not in the built-in dictionary" {
  let rule = @rule.Abbreviation::new()
  assert_eq(
    violations(rule, [
      declaration_named("titleRes"),
      declaration_named("cacheDir"),
      declaration_named("env"),
      declaration_named("doc"),
      declaration_named("len"),
      declaration_named("pos"),
      declaration_named("src"),
    ]),
    [],
  )
}

///|
fn declaration_named(
  name : String,
  kind~ : @declaration.Kind = Variable,
) -> @declaration.Declaration {
  @declaration.Declaration::new(name, kind, 3, 7)
}

///|
fn messages(
  rule : &@rule.Rule,
  severity : @rule.Severity,
  declaration : @declaration.Declaration,
) -> Array[String] {
  @rule.run([declaration], [@rule.Configured::new(rule, severity)]).map(fn(d) {
    "\{d.rule_id()}/\{d.line()}:\{d.column()}/\{d.name()}"
  })
}

///|
test "single-letter names are reported with their position" {
  let rule = @rule.SingleLetterName::new()
  assert_eq(messages(rule, Warn, declaration_named("x")), [
    "single-letter-name/3:7/x",
  ])
  assert_eq(messages(rule, Warn, declaration_named("T", kind=Class)), [
    "single-letter-name/3:7/T",
  ])
}

///|
test "multi-letter names are accepted" {
  let rule = @rule.SingleLetterName::new()
  assert_eq(messages(rule, Warn, declaration_named("index")), [])
  assert_eq(messages(rule, Warn, declaration_named("x1")), [])
}

///|
test "an underscore placeholder is not a single-letter name" {
  let rule = @rule.SingleLetterName::new()
  assert_eq(messages(rule, Warn, declaration_named("_")), [])
}

///|
test "explicitly allowed single-letter names are accepted" {
  let rule = @rule.SingleLetterName::new(allowed=["i", "j"])
  assert_eq(messages(rule, Warn, declaration_named("i")), [])
  assert_eq(messages(rule, Warn, declaration_named("x")), [
    "single-letter-name/3:7/x",
  ])
}

///|
test "rules switched off report nothing" {
  let rule = @rule.SingleLetterName::new()
  assert_eq(messages(rule, Off, declaration_named("x")), [])
}

///|
test "diagnostics carry the configured severity and an explanatory message" {
  let rule = @rule.SingleLetterName::new()
  let diagnostics = @rule.run([declaration_named("x")], [
    @rule.Configured::new(rule, Error),
  ])
  assert_eq(diagnostics[0].severity(), Error)
  assert_eq(
    diagnostics[0].message(),
    "Single-letter name `x` does not say what it represents",
  )
}

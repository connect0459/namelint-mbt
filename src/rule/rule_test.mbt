///|
fn declaration_named(
  name : String,
  kind~ : @declaration.Kind = Variable,
  type_annotation? : String,
) -> @declaration.Declaration {
  match type_annotation {
    Some(t) =>
      @declaration.Declaration::new(name, kind, 3, 7, type_annotation=t)
    None => @declaration.Declaration::new(name, kind, 3, 7)
  }
}

///|
fn violations(
  rule : &@rule.Rule,
  declarations : Array[@declaration.Declaration],
) -> Array[String] {
  @rule.run(declarations, [@rule.Configured::new(rule, Warn)]).map(fn(d) {
    "\{d.name()}: \{d.message()}"
  })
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

///|
struct FirstOnly {}

///|
impl @rule.Rule for FirstOnly with fn id(_) {
  "first-only"
}

///|
impl @rule.Rule for FirstOnly with fn check_all(_, declarations) {
  match declarations.get(0) {
    Some(first) => [(first, "inspected as a set")]
    None => []
  }
}

///|
test "rules may inspect all declarations together" {
  let diagnostics = @rule.run(
    [declaration_named("a"), declaration_named("b")],
    [@rule.Configured::new(FirstOnly::{ }, Warn)],
  )
  assert_eq(diagnostics.map(fn(d) { d.name() }), ["a"])
  assert_eq(@rule.Rule::check(FirstOnly::{ }, declaration_named("a")), None)
}

///|
test "diagnostics name the file their declaration came from" {
  let rule = @rule.SingleLetterName::new()
  let diagnostics = @rule.run([declaration_named("x").with_file("a.kt")], [
    @rule.Configured::new(rule, Warn),
  ])
  assert_eq(diagnostics[0].file(), "a.kt")
}

///|
test "diagnostics are ordered by file, line and column regardless of rule order" {
  let rule = @rule.SingleLetterName::new()
  let abbreviation = @rule.Abbreviation::new()
  let late = @declaration.Declaration::new("x", Variable, 9, 1).with_file(
    "a.kt",
  )
  let early = @declaration.Declaration::new("msg", Variable, 2, 1).with_file(
    "a.kt",
  )
  let other = @declaration.Declaration::new("y", Variable, 1, 1).with_file(
    "0.kt",
  )
  let diagnostics = @rule.run([late, early, other], [
    @rule.Configured::new(rule, Warn),
    @rule.Configured::new(abbreviation, Warn),
  ])
  assert_eq(
    diagnostics.map(fn(d) { "\{d.file()}:\{d.line()} \{d.rule_id()}" }),
    [
      "0.kt:1 single-letter-name", "a.kt:2 abbreviation", "a.kt:9 single-letter-name",
    ],
  )
}

///|
test "diagnostics at the same position keep the order of the rules" {
  let first = @rule.SingleLetterName::new()
  let second = @rule.Abbreviation::new(extra=[("m", "message")])
  let diagnostics = @rule.run([declaration_named("m")], [
    @rule.Configured::new(second, Warn),
    @rule.Configured::new(first, Warn),
  ])
  assert_eq(diagnostics.map(fn(d) { d.rule_id() }), [
    "abbreviation", "single-letter-name",
  ])
}

///|
test "single-letter parameters in test code can be exempted" {
  let rule = @rule.SingleLetterName::new(test_parameters=false)
  let in_test = fn(name : String, kind : @declaration.Kind) {
    declaration_named(name, kind~).with_test(true)
  }
  assert_eq(
    violations(rule, [
      in_test("a", Parameter),
      in_test("b", Variable),
      declaration_named("c", kind=Parameter),
    ]),
    [
      "b: Single-letter name `b` does not say what it represents", "c: Single-letter name `c` does not say what it represents",
    ],
  )
}

///|
test "a configured rule exposes its id and severity" {
  let configured = @rule.Configured::new(@rule.SingleLetterName::new(), Error)
  assert_eq(configured.rule_id(), "single-letter-name")
  assert_eq(configured.severity(), Error)
}

///|
test "files are ordered alphabetically, not by path length" {
  let rule = @rule.SingleLetterName::new()
  let diagnostics = @rule.run(
    [
      @declaration.Declaration::new("x", Variable, 1, 1).with_file("b.kt"),
      @declaration.Declaration::new("y", Variable, 1, 1).with_file(
        "a/long/path.kt",
      ),
      @declaration.Declaration::new("z", Variable, 1, 1).with_file("a.kt"),
    ],
    [@rule.Configured::new(rule, Warn)],
  )
  assert_eq(diagnostics.map(fn(d) { d.file() }), [
    "a.kt", "a/long/path.kt", "b.kt",
  ])
}

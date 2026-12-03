///|
fn report(diagnostics : Array[@rule.Diagnostic]) -> Array[String] {
  diagnostics.map(fn(d) {
    "\{d.line()}:\{d.column()} \{d.rule_id()} \{d.name()}"
  })
}

///|
test "Kotlin source with a single-letter property and parameter is reported" {
  let source =
    #|val x = 1
    #|fun area(w: Int, height: Int): Int = w * height
  assert_eq(report(@lint.lint_kotlin(source)), [
    "1:5 single-letter-name x", "2:10 single-letter-name w",
  ])
}

///|
test "Kotlin source with descriptive names produces no diagnostics" {
  let source = "class Account(val balance: Int)\nfun deposit(amount: Int) {}"
  assert_eq(report(@lint.lint_kotlin(source)), [])
}

///|
test "default rules report single-letter names as warnings" {
  let diagnostics = @lint.lint_kotlin("val x = 1")
  assert_eq(diagnostics[0].severity(), Warn)
}

///|
test "callers can supply their own rule configuration" {
  let rule = @rule.SingleLetterName::new(allowed=["x"])
  let diagnostics = @lint.lint_kotlin("val x = 1\nval y = 2", rules=[
    @rule.Configured::new(rule, Error),
  ])
  assert_eq(report(diagnostics), ["2:5 single-letter-name y"])
  assert_eq(diagnostics[0].severity(), Error)
}

///|
test "default rules report abbreviated Kotlin names" {
  assert_eq(report(@lint.lint_kotlin("fun send(msg: String) {}")), [
    "1:10 abbreviation msg",
  ])
}

///|
test "default rules report type names embedded in Kotlin variable names" {
  assert_eq(
    report(@lint.lint_kotlin("val userList: List<User> = emptyList()")),
    ["1:5 type-metadata userList"],
  )
}

///|
test "default rules report Kotlin interfaces named after the I prefix convention" {
  assert_eq(report(@lint.lint_kotlin("interface IParser")), [
    "1:11 interface-suffix IParser",
  ])
}

///|
test "default rules report Boolean names that lack a prefix or are negated" {
  let source = "val status: Boolean = true\nval isNotReady: Boolean = false"
  assert_eq(report(@lint.lint_kotlin(source)), [
    "1:5 boolean-prefix status", "2:5 negated-boolean isNotReady",
  ])
}

///|
test "default rules report acronym casing that differs within one file" {
  let source = "class XmlParser\nclass XMLWriter"
  assert_eq(report(@lint.lint_kotlin(source)), ["2:7 acronym-case XMLWriter"])
}

///|
test "Swift source is linted with the default rules" {
  let source = "protocol ParsingProtocol {}\nvar enabled: Bool = true\nfunc send(msg: String) {}"
  assert_eq(report(@lint.lint_swift(source)), [
    "3:11 abbreviation msg", "1:10 interface-suffix ParsingProtocol", "2:5 boolean-prefix enabled",
  ])
}

///|
test "PHP source is linted with the default rules" {
  let source = "<?php\nfunction send(string $msg, bool $enabled) {}"
  assert_eq(report(@lint.lint_php(source)), [
    "2:23 abbreviation msg", "2:34 boolean-prefix enabled",
  ])
}

///|
test "PHP keeps the Interface suffix that its community convention requires" {
  assert_eq(report(@lint.lint_php("<?php\ninterface ClockInterface {}")), [])
  assert_eq(report(@lint.lint_kotlin("interface ClockInterface")), [
    "1:11 interface-suffix ClockInterface",
  ])
}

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
    "1:10 interface-suffix ParsingProtocol", "2:5 boolean-prefix enabled", "3:11 abbreviation msg",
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

///|
fn located(diagnostics : Array[@rule.Diagnostic]) -> Array[String] {
  diagnostics.map(fn(d) {
    "\{d.file()}:\{d.line()}:\{d.column()} \{d.rule_id()} \{d.name()}"
  })
}

///|
fn vocabulary_of(text : String) -> @vocabulary.Vocabulary {
  @vocabulary.Vocabulary::parse(text) catch {
    Invalid(message) => abort(message)
  }
}

///|
test "vocabulary synonyms drive the synonym rule" {
  let vocabulary = vocabulary_of(
    "{\"synonyms\": [{\"canonical\": \"delete\", \"aliases\": [\"remove\"]}]}",
  )
  assert_eq(report(@lint.lint_kotlin("fun removeUser() {}", vocabulary~)), [
    "1:5 synonym removeUser",
  ])
  assert_eq(report(@lint.lint_kotlin("fun removeUser() {}")), [])
}

///|
test "vocabulary abbreviations are allowed or extended" {
  let vocabulary = vocabulary_of(
    "{\"allowed_abbreviations\": [\"msg\"], \"abbreviations\": {\"ap\": \"accountsPayable\"}}",
  )
  assert_eq(
    report(@lint.lint_kotlin("val msg = 1\nval apTotal = 2", vocabulary~)),
    ["2:5 abbreviation apTotal"],
  )
}

///|
test "vocabulary acronyms join the acronym rule" {
  let vocabulary = vocabulary_of("{\"acronyms\": [\"kyc\"]}")
  assert_eq(
    report(@lint.lint_kotlin("class KycForm\nclass KYCResult", vocabulary~)),
    ["2:7 acronym-case KYCResult"],
  )
}

///|
test "consistency is checked across the sources of one language" {
  let sources = [
    @lint.Source::new("a.kt", Kotlin, "class XmlParser"),
    @lint.Source::new("b.kt", Kotlin, "class XMLWriter"),
  ]
  assert_eq(located(@lint.lint_sources(sources)), [
    "b.kt:1:7 acronym-case XMLWriter",
  ])
}

///|
test "consistency is not compared between languages" {
  let sources = [
    @lint.Source::new("a.kt", Kotlin, "class XmlParser"),
    @lint.Source::new("b.php", Php, "<?php\nclass XMLWriter {}"),
  ]
  assert_eq(located(@lint.lint_sources(sources)), [])
}

///|
test "each language is linted with its own default rules" {
  let sources = [
    @lint.Source::new("a.kt", Kotlin, "interface ClockInterface"),
    @lint.Source::new("b.php", Php, "<?php\ninterface ClockInterface {}"),
    @lint.Source::new("c.swift", Swift, "var x = 1"),
  ]
  assert_eq(located(@lint.lint_sources(sources)), [
    "a.kt:1:11 interface-suffix ClockInterface", "c.swift:1:5 single-letter-name x",
  ])
}

///|
test "explicit rules replace the default rules for every language" {
  let rule = @rule.SingleLetterName::new()
  let sources = [
    @lint.Source::new("a.kt", Kotlin, "val x = 1\nval msg = 2"),
    @lint.Source::new("b.swift", Swift, "var y = 1"),
  ]
  assert_eq(
    located(
      @lint.lint_sources(sources, rules=[@rule.Configured::new(rule, Warn)]),
    ),
    ["a.kt:1:5 single-letter-name x", "b.swift:1:5 single-letter-name y"],
  )
}

///|
test "vocabulary boolean prefixes are accepted" {
  let vocabulary = vocabulary_of("{\"boolean_prefixes\": [\"use\"]}")
  let source = "val useCache: Boolean = true\nval cache: Boolean = true"
  assert_eq(report(@lint.lint_kotlin(source, vocabulary~)), [
    "2:5 boolean-prefix cache",
  ])
}

///|
test "allowed names are never reported by any rule" {
  let vocabulary = vocabulary_of(
    "{\"allowed_names\": [\"sdkInt\", \"IDependencies\"]}",
  )
  let source = "val sdkInt = 1\ninterface IDependencies\nval otherInt = 2"
  assert_eq(report(@lint.lint_kotlin(source)), [
    "1:5 type-metadata sdkInt", "2:11 interface-suffix IDependencies", "3:5 type-metadata otherInt",
  ])
  assert_eq(report(@lint.lint_kotlin(source, vocabulary~)), [
    "3:5 type-metadata otherInt",
  ])
}

///|
test "allowed names still count when consistency is judged" {
  let vocabulary = vocabulary_of("{\"allowed_names\": [\"XMLWriter\"]}")
  let source = "class XmlParser\nclass XmlClient\nclass XMLWriter\nclass XMLReader"
  assert_eq(report(@lint.lint_kotlin(source, vocabulary~)), [
    "4:7 acronym-case XMLReader",
  ])
}

///|
test "Swift parameters are exempt from the Boolean prefix rule but other languages are not" {
  assert_eq(
    report(
      @lint.lint_swift("func show(animated: Bool) {}\nvar enabled: Bool = true"),
    ),
    ["2:5 boolean-prefix enabled"],
  )
  assert_eq(report(@lint.lint_kotlin("fun show(animated: Boolean) {}")), [
    "1:10 boolean-prefix animated",
  ])
}

///|
test "test directories and test files are recognized by their path" {
  for
    path in [
      "app/src/test/kotlin/Foo.kt", "app/src/androidTest/Foo.kt", "tests/Unit/Foo.php",
      "Tests/FooTests/Foo.swift", "Pkg/SwiftPMTests/Foo.swift", "src/FooTest.php",
      "Sources/FooTests.swift", "a/Test/Foo.php", "a/tests/Foo.php",
    ] {
    assert_eq(@lint.is_test_path(path), true)
  }
  for
    path in [
      "app/src/main/kotlin/Foo.kt", "src/AbTest/Foo.php", "src/Latest.kt", "src/Contest.php",
      "Foo.kt", "", "src/Attestation/Foo.php",
    ] {
    assert_eq(@lint.is_test_path(path), false)
  }
}

///|
test "Boolean and single-letter parameters are tolerated in test code only" {
  let source = "fun check(expected: Boolean, a: Int) {}"
  let sources = [
    @lint.Source::new("src/main/Check.kt", Kotlin, source),
    @lint.Source::new("src/test/CheckTest.kt", Kotlin, source),
  ]
  assert_eq(located(@lint.lint_sources(sources)), [
    "src/main/Check.kt:1:11 boolean-prefix expected", "src/main/Check.kt:1:30 single-letter-name a",
  ])
}

///|
test "test code keeps the rules that were not relaxed" {
  let sources = [
    @lint.Source::new("src/test/MsgTest.kt", Kotlin, "val msg = 1\nval x = 2"),
  ]
  assert_eq(located(@lint.lint_sources(sources)), [
    "src/test/MsgTest.kt:1:5 abbreviation msg", "src/test/MsgTest.kt:2:5 single-letter-name x",
  ])
}

///|
test "every built-in rule has an id" {
  assert_eq(@lint.rule_ids(), [
    "single-letter-name", "abbreviation", "type-metadata", "interface-suffix", "boolean-prefix",
    "negated-boolean", "acronym-case", "synonym",
  ])
}

///|
test "severities set per rule apply to every language" {
  let severities = @lint.Severities::new(global=[
    ("interface-suffix", Off),
    ("abbreviation", Error),
  ])
  assert_eq(report(@lint.lint_kotlin("interface IFoo", severities~)), [])
  let diagnostics = @lint.lint_kotlin("val msg = 1", severities~)
  assert_eq(diagnostics[0].severity(), Error)
}

///|
test "a language override beats the global severity for that language only" {
  let severities = @lint.Severities::new(global=[("abbreviation", Error)], by_language=[
    (Swift, [("abbreviation", Off)]),
  ])
  assert_eq(report(@lint.lint_swift("let msg = 1", severities~)), [])
  assert_eq(report(@lint.lint_kotlin("val msg = 1", severities~)), [
    "1:5 abbreviation msg",
  ])
}

///|
test "interface-suffix is off for PHP by default but can be switched on" {
  let source = "<?php\ninterface ClockInterface {}"
  assert_eq(report(@lint.lint_php(source)), [])
  let severities = @lint.Severities::new(by_language=[
    (Php, [("interface-suffix", Warn)]),
  ])
  assert_eq(report(@lint.lint_php(source, severities~)), [
    "2:11 interface-suffix ClockInterface",
  ])
}

///|
test "severities apply to many sources at once" {
  let severities = @lint.Severities::new(global=[("single-letter-name", Error)])
  let sources = [@lint.Source::new("a.kt", Kotlin, "val x = 1")]
  assert_eq(@lint.lint_sources(sources, severities~)[0].severity(), Error)
}

///|
test "a narrowed synonym group only reports leading words of functions" {
  let vocabulary = vocabulary_of(
    "{\"synonyms\": [{\"canonical\": \"show\", \"aliases\": [\"display\"], \"kinds\": [\"function\"], \"position\": \"first\"}]}",
  )
  let source = "fun displayList() {}\nval displayOrder = 1\nfun pointDisplay() {}"
  assert_eq(report(@lint.lint_kotlin(source, vocabulary~)), [
    "1:5 synonym displayList",
  ])
}

///|
test "a source can be marked as test or production code explicitly" {
  let source = "fun check(expected: Boolean) {}"
  let marked = @lint.Source::new("src/main/Check.kt", Kotlin, source).with_test(
    true,
  )
  assert_eq(located(@lint.lint_sources([marked])), [])
  let unmarked = @lint.Source::new("src/test/CheckTest.kt", Kotlin, source).with_test(
    false,
  )
  assert_eq(located(@lint.lint_sources([unmarked])).length(), 1)
}

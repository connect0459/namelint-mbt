///|
fn rules_of(patterns : Array[String]) -> @gitignore.Rules {
  @gitignore.Rules::parse(patterns.join("\n"))
}

///|
test "configured patterns add test code to the built-in rules" {
  let rules = rules_of(["**/spec/**", "*Spec.kt"])
  assert_eq(
    @cli.is_test_source("/proj/src/spec/A.kt", Some(rules), "/proj"),
    true,
  )
  assert_eq(
    @cli.is_test_source("/proj/src/FooSpec.kt", Some(rules), "/proj"),
    true,
  )
  assert_eq(
    @cli.is_test_source("/proj/src/test/A.kt", Some(rules), "/proj"),
    true,
  )
  assert_eq(
    @cli.is_test_source("/proj/src/main/A.kt", Some(rules), "/proj"),
    false,
  )
}

///|
test "a negated pattern removes built-in test code" {
  let rules = rules_of(["!legacy/tests/**"])
  assert_eq(
    @cli.is_test_source("/proj/legacy/tests/A.kt", Some(rules), "/proj"),
    false,
  )
  assert_eq(
    @cli.is_test_source("/proj/new/tests/A.kt", Some(rules), "/proj"),
    true,
  )
}

///|
test "patterns only apply below the configuration directory" {
  let rules = rules_of(["**/spec/**"])
  assert_eq(
    @cli.is_test_source("/elsewhere/spec/A.kt", Some(rules), "/proj"),
    false,
  )
  assert_eq(
    @cli.is_test_source("/elsewhere/tests/A.kt", Some(rules), "/proj"),
    true,
  )
  assert_eq(
    @cli.is_test_source("/projx/spec/A.kt", Some(rules), "/proj"),
    false,
  )
}

///|
test "without configured patterns only the built-in rules apply" {
  assert_eq(@cli.is_test_source("/proj/spec/A.kt", None, "/proj"), false)
  assert_eq(@cli.is_test_source("/proj/tests/A.kt", None, "/proj"), true)
}

///|
test "relative source paths are resolved before patterns are applied" {
  let root = fixture()
  let rules = rules_of(["src/"])
  let base = @cli.absolute_path(root)
  assert_eq(@cli.is_test_source(root + "/src/Main.kt", Some(rules), base), true)
  assert_eq(
    @cli.is_test_source(root + "/other/Main.kt", Some(rules), base),
    false,
  )
  remove_all(root)
}

///|
test "the base of the patterns is the directory of the configuration file" {
  let config = @config.Config::parse("{\"tests\": [\"spec/\"]}")
  let (rules, base) = @cli.test_rules(config, "/namelint.json")
  assert_eq(base, "/")
  assert_eq(rules is Some(_), true)
  let (none, here) = @cli.test_rules(@config.Config::empty(), "namelint.json")
  assert_eq(none is None, true)
  assert_eq(here, @cli.absolute_path("."))
}

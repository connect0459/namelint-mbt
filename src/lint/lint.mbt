///|
pub(all) enum Language {
  Kotlin
  Swift
  Php
}

///|
pub fn default_rules(language : Language) -> Array[@rule.Configured] {
  let rules = [
    @rule.Configured::new(@rule.SingleLetterName::new(), Warn),
    @rule.Configured::new(@rule.Abbreviation::new(), Warn),
    @rule.Configured::new(@rule.TypeMetadata::new(), Warn),
    @rule.Configured::new(@rule.BooleanPrefix::new(), Warn),
    @rule.Configured::new(@rule.NegatedBoolean::new(), Warn),
    @rule.Configured::new(@rule.AcronymCase::new(), Warn),
  ]
  match language {
    Php => rules
    Kotlin | Swift => {
      rules.insert(3, @rule.Configured::new(@rule.InterfaceSuffix::new(), Warn))
      rules
    }
  }
}

///|
pub fn lint_kotlin(
  source : String,
  rules~ : Array[@rule.Configured] = default_rules(Kotlin),
) -> Array[@rule.Diagnostic] {
  @rule.run(@kotlin.scan(source), rules)
}

///|
pub fn lint_swift(
  source : String,
  rules~ : Array[@rule.Configured] = default_rules(Swift),
) -> Array[@rule.Diagnostic] {
  @rule.run(@swift.scan(source), rules)
}

///|
pub fn lint_php(
  source : String,
  rules~ : Array[@rule.Configured] = default_rules(Php),
) -> Array[@rule.Diagnostic] {
  @rule.run(@php.scan(source), rules)
}

///|
pub fn default_rules() -> Array[@rule.Configured] {
  [
    @rule.Configured::new(@rule.SingleLetterName::new(), Warn),
    @rule.Configured::new(@rule.Abbreviation::new(), Warn),
    @rule.Configured::new(@rule.TypeMetadata::new(), Warn),
    @rule.Configured::new(@rule.InterfaceSuffix::new(), Warn),
    @rule.Configured::new(@rule.BooleanPrefix::new(), Warn),
    @rule.Configured::new(@rule.NegatedBoolean::new(), Warn),
    @rule.Configured::new(@rule.AcronymCase::new(), Warn),
  ]
}

///|
pub fn lint_kotlin(
  source : String,
  rules~ : Array[@rule.Configured] = default_rules(),
) -> Array[@rule.Diagnostic] {
  @rule.run(@kotlin.scan(source), rules)
}

///|
pub fn lint_swift(
  source : String,
  rules~ : Array[@rule.Configured] = default_rules(),
) -> Array[@rule.Diagnostic] {
  @rule.run(@swift.scan(source), rules)
}

///|
fn is_boolean_type(type_annotation : String?) -> Bool {
  match type_annotation {
    Some("Boolean") | Some("Boolean?") => true
    _ => false
  }
}

///|
let builtin_boolean_prefixes : Array[String] = [
  "is", "has", "can", "should", "was", "will", "does", "did", "are", "have",
]

///|
pub struct BooleanPrefix {
  priv prefixes : Array[String]
  priv parameters : Bool
  priv test_parameters : Bool
}

///|
pub fn BooleanPrefix::new(
  prefixes~ : Array[String] = builtin_boolean_prefixes,
  extra~ : Array[String] = [],
  parameters~ : Bool = true,
  test_parameters~ : Bool = true,
) -> BooleanPrefix {
  {
    prefixes: (prefixes + extra).map(fn(prefix) { prefix.to_lower() }),
    parameters,
    test_parameters,
  }
}

///|
pub impl Rule for BooleanPrefix with fn id(_) {
  "boolean-prefix"
}

///|
pub impl Rule for BooleanPrefix with fn check(self, declaration) {
  match declaration.kind() {
    Variable => ()
    Parameter if self.parameters &&
      (self.test_parameters || !declaration.in_test()) => ()
    _ => return None
  }
  if !is_boolean_type(declaration.type_annotation()) {
    return None
  }
  let words = declaration.name().lower_words()
  if words.length() > 0 && self.prefixes.contains(words[0]) {
    return None
  }
  Some("Boolean name should start with one of \{self.prefixes.join(", ")}")
}

///|
let builtin_negations : Array[String] = [
  "not", "no", "non", "invalid", "disabled", "disable", "inactive", "unavailable",
  "incomplete", "unable", "unsupported",
]

///|
pub struct NegatedBoolean {
  priv negations : Array[String]
}

///|
pub fn NegatedBoolean::new(
  negations~ : Array[String] = builtin_negations,
) -> NegatedBoolean {
  { negations: negations.map(fn(word) { word.to_lower() }), }
}

///|
pub impl Rule for NegatedBoolean with fn id(_) {
  "negated-boolean"
}

///|
pub impl Rule for NegatedBoolean with fn check(self, declaration) {
  match declaration.kind() {
    Variable | Parameter | Function => ()
    _ => return None
  }
  if !is_boolean_type(declaration.type_annotation()) {
    return None
  }
  for word in declaration.name().words() {
    if self.negations.contains(word.to_lower()) {
      return Some(
        "Boolean name contains the negation `\{word}`; prefer a positive form",
      )
    }
  }
  None
}

///|
pub struct Synonym {
  priv groups : Array[(String, Array[String])]
}

///|
pub fn Synonym::new(groups : Array[(String, Array[String])]) -> Synonym {
  {
    groups: groups.map(fn(group) {
      (
        group.0.to_lower(),
        group.1.map(fn(name_variant) { name_variant.to_lower() }),
      )
    }),
  }
}

///|
fn Synonym::canonical_of(self : Synonym, word : String) -> String? {
  let lower = word.to_lower()
  for group in self.groups {
    if group.1.contains(lower) {
      return Some(group.0)
    }
  }
  None
}

///|
pub impl Rule for Synonym with fn id(_) {
  "synonym"
}

///|
pub impl Rule for Synonym with fn check(self, declaration) {
  let findings : Array[String] = []
  for word in declaration.name().words() {
    match self.canonical_of(word) {
      Some(canonical) =>
        findings.push(
          "`\{word}` is not the project's word for this concept; use `\{canonical}`",
        )
      None => ()
    }
  }
  if findings.is_empty() {
    None
  } else {
    Some(findings.join(", "))
  }
}

///|
pub struct SynonymGroup {
  priv canonical : String
  priv aliases : Array[String]
  priv kinds : Array[String]
  priv first_word_only : Bool
}

///|
pub fn SynonymGroup::new(
  canonical : String,
  aliases : Array[String],
  kinds~ : Array[String] = [],
  first_word_only~ : Bool = false,
) -> SynonymGroup {
  {
    canonical: canonical.to_lower(),
    aliases: aliases.map(fn(word) { word.to_lower() }),
    kinds: kinds.map(fn(kind) { kind.to_lower() }),
    first_word_only,
  }
}

///|
fn kind_category(kind : @declaration.Kind) -> String {
  match kind {
    Function => "function"
    Variable => "variable"
    Parameter => "parameter"
    Constant | EnumCase => "constant"
    Class | Object | Interface | Struct | Enum | Protocol | Trait | TypeAlias =>
      "type"
  }
}

///|
fn SynonymGroup::applies_to(
  self : SynonymGroup,
  kind : @declaration.Kind,
) -> Bool {
  self.kinds.is_empty() || self.kinds.contains(kind_category(kind))
}

///|
pub struct Synonym {
  priv groups : Array[SynonymGroup]
}

///|
pub fn Synonym::new(groups : Array[SynonymGroup]) -> Synonym {
  { groups: groups.copy(), }
}

///|
fn Synonym::canonical_of(
  self : Synonym,
  word : String,
  index : Int32,
  kind : @declaration.Kind,
) -> String? {
  let lower = word.to_lower()
  for group in self.groups {
    if group.applies_to(kind) &&
      (!group.first_word_only || index == 0) &&
      group.aliases.contains(lower) {
      return Some(group.canonical)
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
  let words = declaration.name().words()
  for index in 0..<words.length() {
    let word = words[index]
    match self.canonical_of(word, index, declaration.kind()) {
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

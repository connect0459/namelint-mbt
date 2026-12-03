///|
pub suberror VocabularyError {
  Invalid(String)
}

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
  { canonical, aliases: aliases.copy(), kinds: kinds.copy(), first_word_only, }
}

///|
pub fn SynonymGroup::canonical(self : SynonymGroup) -> String {
  self.canonical
}

///|
pub fn SynonymGroup::aliases(self : SynonymGroup) -> Array[String] {
  self.aliases.copy()
}

///|
pub fn SynonymGroup::kinds(self : SynonymGroup) -> Array[String] {
  self.kinds.copy()
}

///|
pub fn SynonymGroup::first_word_only(self : SynonymGroup) -> Bool {
  self.first_word_only
}

///|
pub struct Vocabulary {
  priv synonyms : Array[SynonymGroup]
  priv allowed_abbreviations : Array[String]
  priv abbreviations : Array[(String, String)]
  priv acronyms : Array[String]
  priv allowed_names : Array[String]
  priv boolean_prefixes : Array[String]
}

///|
pub fn Vocabulary::new(
  synonyms~ : Array[SynonymGroup] = [],
  allowed_abbreviations~ : Array[String] = [],
  abbreviations~ : Array[(String, String)] = [],
  acronyms~ : Array[String] = [],
  allowed_names~ : Array[String] = [],
  boolean_prefixes~ : Array[String] = [],
) -> Vocabulary {
  {
    synonyms,
    allowed_abbreviations,
    abbreviations,
    acronyms,
    allowed_names,
    boolean_prefixes,
  }
}

///|
pub fn Vocabulary::empty() -> Vocabulary {
  Vocabulary::new()
}

///|
pub fn Vocabulary::synonyms(self : Vocabulary) -> Array[SynonymGroup] {
  self.synonyms.copy()
}

///|
pub fn Vocabulary::allowed_abbreviations(self : Vocabulary) -> Array[String] {
  self.allowed_abbreviations.copy()
}

///|
pub fn Vocabulary::abbreviations(self : Vocabulary) -> Array[(String, String)] {
  self.abbreviations.copy()
}

///|
pub fn Vocabulary::allowed_names(self : Vocabulary) -> Array[String] {
  self.allowed_names.copy()
}

///|
pub fn Vocabulary::boolean_prefixes(self : Vocabulary) -> Array[String] {
  self.boolean_prefixes.copy()
}

///|
pub fn Vocabulary::acronyms(self : Vocabulary) -> Array[String] {
  self.acronyms.copy()
}

///|
fn word(text : String) -> String raise VocabularyError {
  if text.is_empty() ||
    text.iter().any(fn(c) { c == ' ' || c == '\t' || c == '\n' || c == '\r' }) {
    raise Invalid(
      "Words must be non-empty and contain no whitespace: `\{text}`",
    )
  }
  text.to_lower()
}

///|
fn names(value : Json, section : String) -> Array[String] raise VocabularyError {
  match value {
    Array(items) =>
      items.map(fn(item) raise VocabularyError {
        match item {
          String(text) => {
            ignore(word(text))
            text
          }
          _ => raise Invalid("`\{section}` must be an array of strings")
        }
      })
    _ => raise Invalid("`\{section}` must be an array of strings")
  }
}

///|
fn words(value : Json, section : String) -> Array[String] raise VocabularyError {
  match value {
    Array(items) =>
      items.map(fn(item) raise VocabularyError {
        match item {
          String(text) => word(text)
          _ => raise Invalid("`\{section}` must be an array of strings")
        }
      })
    _ => raise Invalid("`\{section}` must be an array of strings")
  }
}

///|
let kind_categories : Array[String] = [
  "function", "type", "variable", "parameter", "constant",
]

///|
fn kind_names(value : Json) -> Array[String] raise VocabularyError {
  match value {
    Array(items) =>
      items.map(fn(item) raise VocabularyError {
        match item {
          String(text) => {
            let lower = text.to_lower()
            if !kind_categories.contains(lower) {
              raise Invalid(
                "Unknown kind `\{text}`; use function, type, variable, parameter or constant",
              )
            }
            lower
          }
          _ => raise Invalid("`kinds` must be an array of strings")
        }
      })
    _ => raise Invalid("`kinds` must be an array of strings")
  }
}

///|
fn synonym_groups(value : Json) -> Array[SynonymGroup] raise VocabularyError {
  let shape = "Each synonym group needs a string `canonical` and an array of string `aliases`"
  let items = match value {
    Array(items) => items
    _ => raise Invalid("`synonyms` must be an array of objects")
  }
  let seen : Array[String] = []
  let groups : Array[SynonymGroup] = []
  for item in items {
    let object = match item {
      Object(object) => object
      _ => raise Invalid("`synonyms` must be an array of objects")
    }
    let canonical = match object.get("canonical") {
      Some(String(text)) => word(text)
      _ => raise Invalid(shape)
    }
    let aliases = match object.get("aliases") {
      Some(Array(entries)) =>
        entries.map(fn(entry) raise VocabularyError {
          match entry {
            String(text) => word(text)
            _ => raise Invalid(shape)
          }
        })
      _ => raise Invalid(shape)
    }
    let mut kinds : Array[String] = []
    let mut first_word_only = false
    for key, option in object {
      match key {
        "canonical" | "aliases" => ()
        "kinds" => kinds = kind_names(option)
        "position" =>
          match option {
            String("first") => first_word_only = true
            String("any") => first_word_only = false
            _ => raise Invalid("`position` must be \"first\" or \"any\"")
          }
        _ => raise Invalid("Unknown key `\{key}` in a synonym group")
      }
    }
    for entry in [canonical, ..aliases] {
      if seen.contains(entry) {
        if aliases.contains(canonical) && entry == canonical {
          raise Invalid("`\{entry}` cannot be an alias of itself")
        }
        raise Invalid("`\{entry}` is defined more than once in `synonyms`")
      }
      seen.push(entry)
    }
    groups.push(SynonymGroup::new(canonical, aliases, kinds~, first_word_only~))
  }
  groups
}

///|
fn expansions(value : Json) -> Array[(String, String)] raise VocabularyError {
  match value {
    Object(object) => {
      let entries : Array[(String, String)] = []
      for key, entry in object {
        match entry {
          String(text) => entries.push((word(key), text))
          _ => raise Invalid("`abbreviations` must be an object of strings")
        }
      }
      entries
    }
    _ => raise Invalid("`abbreviations` must be an object of strings")
  }
}

///|
pub fn Vocabulary::parse(text : String) -> Vocabulary raise VocabularyError {
  let root = @json.parse(text) catch {
    error => raise Invalid("Invalid JSON: \{error}")
  }
  Vocabulary::from_json(root)
}

///|
pub fn Vocabulary::from_json(root : Json) -> Vocabulary raise VocabularyError {
  let object = match root {
    Object(object) => object
    _ => raise Invalid("The vocabulary must be a JSON object")
  }
  let mut synonyms : Array[SynonymGroup] = []
  let mut allowed : Array[String] = []
  let mut abbreviations : Array[(String, String)] = []
  let mut acronyms : Array[String] = []
  let mut allowed_names : Array[String] = []
  let mut boolean_prefixes : Array[String] = []
  for key, value in object {
    match key {
      "synonyms" => synonyms = synonym_groups(value)
      "allowed_abbreviations" => allowed = words(value, key)
      "abbreviations" => abbreviations = expansions(value)
      "acronyms" => acronyms = words(value, key)
      "allowed_names" => allowed_names = names(value, key)
      "boolean_prefixes" => boolean_prefixes = words(value, key)
      _ => raise Invalid("Unknown key `\{key}`")
    }
  }
  Vocabulary::new(
    synonyms~,
    allowed_abbreviations=allowed,
    abbreviations~,
    acronyms~,
    allowed_names~,
    boolean_prefixes~,
  )
}

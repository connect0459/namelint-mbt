///|
let builtin_acronyms : Array[String] = [
  "api", "css", "dns", "html", "http", "https", "id", "io", "ip", "json", "jwt",
  "sdk", "sql", "tcp", "ui", "uri", "url", "uuid", "xml", "yaml",
]

///|
#derive(Eq)
priv enum AcronymStyle {
  Upper
  Capitalized
}

///|
priv struct Occurrence {
  declaration : @declaration.Declaration
  key : String
  style : AcronymStyle
  word : String
}

///|
pub struct AcronymCase {
  priv acronyms : Array[String]
}

///|
pub fn AcronymCase::new(
  acronyms~ : Array[String] = builtin_acronyms,
  extra~ : Array[String] = [],
) -> AcronymCase {
  { acronyms: (acronyms + extra).map(fn(word) { word.to_lower() }), }
}

///|
fn classify(word : String) -> AcronymStyle? {
  let chars = word.to_array()
  if chars.length() >= 2 && chars.all(fn(c) { c >= 'A' && c <= 'Z' }) {
    return Some(Upper)
  }
  if chars.length() >= 2 &&
    chars[0] >= 'A' &&
    chars[0] <= 'Z' &&
    chars[1:].iter().all(fn(c) { c >= 'a' && c <= 'z' }) {
    return Some(Capitalized)
  }
  None
}

///|
fn AcronymCase::occurrences(
  self : AcronymCase,
  declarations : Array[@declaration.Declaration],
) -> Array[Occurrence] {
  let found : Array[Occurrence] = []
  for declaration in declarations {
    match declaration.name().convention() {
      Camel | Pascal =>
        for word in declaration.name().words() {
          let key = word.to_lower()
          if self.acronyms.contains(key) {
            match classify(word) {
              Some(style) => found.push({ declaration, key, style, word, })
              None => ()
            }
          }
        }
      _ => ()
    }
  }
  found
}

///|
pub impl Rule for AcronymCase with fn id(_) {
  "acronym-case"
}

///|
pub impl Rule for AcronymCase with fn check_all(self, declarations) {
  let found = self.occurrences(declarations)
  let violations : Array[(@declaration.Declaration, String)] = []
  for key in self.acronyms {
    let of_key = found.filter(fn(o) { o.key == key })
    let upper = of_key.filter(fn(o) { o.style == Upper })
    let capitalized = of_key.filter(fn(o) { o.style == Capitalized })
    if upper.is_empty() || capitalized.is_empty() {
      continue
    }
    let upper_wins = upper.length() > capitalized.length() ||
      (upper.length() == capitalized.length() && of_key[0].style == Upper)
    let (reference, rejected) = if upper_wins {
      (upper[0], capitalized)
    } else {
      (capitalized[0], upper)
    }
    for occurrence in rejected {
      violations.push(
        (
          occurrence.declaration,
          "Acronym casing is inconsistent: `\{occurrence.word}` here, but `\{reference.word}` is used elsewhere",
        ),
      )
    }
  }
  violations
}

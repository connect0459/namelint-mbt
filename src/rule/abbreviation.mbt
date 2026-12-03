///|
let builtin_abbreviations : Array[(String, String)] = [
  ("acct", "account"),
  ("addr", "address"),
  ("arr", "array"),
  ("attr", "attribute"),
  ("btn", "button"),
  ("buf", "buffer"),
  ("calc", "calculate"),
  ("cfg", "configuration"),
  ("cnt", "count"),
  ("conf", "configuration"),
  ("ctx", "context"),
  ("curr", "current"),
  ("dest", "destination"),
  ("dict", "dictionary"),
  ("dir", "directory"),
  ("doc", "document"),
  ("elem", "element"),
  ("env", "environment"),
  ("err", "error"),
  ("idx", "index"),
  ("len", "length"),
  ("lst", "list"),
  ("mgr", "manager"),
  ("msg", "message"),
  ("num", "number"),
  ("obj", "object"),
  ("org", "organization"),
  ("pos", "position"),
  ("prev", "previous"),
  ("ptr", "pointer"),
  ("pwd", "password"),
  ("req", "request"),
  ("res", "response"),
  ("resp", "response"),
  ("src", "source"),
  ("svc", "service"),
  ("tmp", "temporary"),
  ("usr", "user"),
]

///|
pub struct Abbreviation {
  priv dictionary : Array[(String, String)]
  priv allowed : Array[String]
}

///|
pub fn Abbreviation::new(
  extra~ : Array[(String, String)] = [],
  allowed~ : Array[String] = [],
) -> Abbreviation {
  {
    dictionary: builtin_abbreviations + extra,
    allowed: allowed.map(fn(word) { word.to_lower() }),
  }
}

///|
fn Abbreviation::expansion(self : Abbreviation, word : String) -> String? {
  let lower = word.to_lower()
  if self.allowed.contains(lower) {
    return None
  }
  for entry in self.dictionary {
    if entry.0 == lower {
      return Some(entry.1)
    }
  }
  None
}

///|
pub impl Rule for Abbreviation with fn id(_) {
  "abbreviation"
}

///|
pub impl Rule for Abbreviation with fn check(self, declaration) {
  let findings : Array[String] = []
  for word in declaration.name().words() {
    match self.expansion(word) {
      Some(full) =>
        findings.push(
          "Abbreviation `\{word}` should be spelled out as `\{full}`",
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

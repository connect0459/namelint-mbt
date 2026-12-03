///|
let builtin_type_words : Array[String] = [
  "string", "int", "integer", "long", "float", "double", "bool", "boolean", "list",
  "array", "map", "set", "dict", "dictionary", "vector",
]

///|
pub struct TypeMetadata {
  priv type_words : Array[String]
}

///|
pub fn TypeMetadata::new(
  type_words~ : Array[String] = builtin_type_words,
) -> TypeMetadata {
  { type_words: type_words.map(fn(word) { word.to_lower() }), }
}

///|
pub impl Rule for TypeMetadata with fn id(_) {
  "type-metadata"
}

///|
pub impl Rule for TypeMetadata with fn check(self, declaration) {
  match declaration.kind() {
    Variable | Parameter => ()
    _ => return None
  }
  if declaration.name().convention() == ScreamingSnake {
    return None
  }
  let words = declaration.name().words()
  if words.length() < 2 {
    return None
  }
  let last = words[words.length() - 1]
  if self.type_words.contains(last.to_lower()) {
    Some(
      "Type name `\{last}` at the end of the name is already known from the declared type",
    )
  } else {
    None
  }
}

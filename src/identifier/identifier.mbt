///|
#derive(Eq, Debug)
pub(all) enum Convention {
  Lowercase
  Uppercase
  Camel
  Pascal
  Snake
  ScreamingSnake
  Mixed
}

///|
pub struct Identifier {
  priv raw : String
  priv words : Array[String]
}

///|
pub fn Identifier::new(raw : String) -> Identifier {
  { raw, words: split_words(raw), }
}

///|
pub fn Identifier::raw(self : Identifier) -> String {
  self.raw
}

///|
pub fn Identifier::words(self : Identifier) -> Array[String] {
  self.words.copy()
}

///|
pub fn Identifier::lower_words(self : Identifier) -> Array[String] {
  self.words.map(fn(word) { word.to_lower() })
}

///|
pub fn Identifier::convention(self : Identifier) -> Convention {
  let chars = self.raw.to_array()
  let letters = chars.filter(fn(c) { is_upper(c) || is_lower(c) })
  if letters.is_empty() {
    return Mixed
  }
  let has_upper = letters.any(is_upper)
  let has_lower = letters.any(is_lower)
  if chars.contains('_') {
    return match (has_upper, has_lower) {
      (false, _) => Snake
      (true, false) => ScreamingSnake
      (true, true) => Mixed
    }
  }
  match (has_upper, has_lower) {
    (false, _) => Lowercase
    (true, false) => Uppercase
    (true, true) => if is_upper(letters[0]) { Pascal } else { Camel }
  }
}

///|
fn is_upper(c : Char) -> Bool {
  c >= 'A' && c <= 'Z'
}

///|
fn is_lower(c : Char) -> Bool {
  c >= 'a' && c <= 'z'
}

///|
fn is_digit(c : Char) -> Bool {
  c >= '0' && c <= '9'
}

///|
fn is_separator(c : Char) -> Bool {
  c == '_' || c == '-'
}

///|
fn starts_new_word(chars : Array[Char], i : Int32) -> Bool {
  let prev = chars[i - 1]
  let curr = chars[i]
  if is_digit(prev) != is_digit(curr) {
    return true
  }
  if is_lower(prev) && is_upper(curr) {
    return true
  }
  is_upper(prev) &&
  is_upper(curr) &&
  i + 1 < chars.length() &&
  is_lower(chars[i + 1])
}

///|
fn split_words(raw : String) -> Array[String] {
  let words : Array[String] = []
  let current = StringBuilder()
  let chars = raw.to_array()
  for i in 0..<chars.length() {
    let c = chars[i]
    if is_separator(c) {
      flush(words, current)
      continue
    }
    if i > 0 && !is_separator(chars[i - 1]) && starts_new_word(chars, i) {
      flush(words, current)
    }
    current.write_char(c)
  }
  flush(words, current)
  words
}

///|
fn flush(words : Array[String], current : StringBuilder) -> Unit {
  let word = current.to_string()
  if !word.is_empty() {
    words.push(word)
  }
  current.reset()
}

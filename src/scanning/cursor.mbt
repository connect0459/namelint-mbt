///|
let type_terminators : Array[String] = ["=", ",", ")", "{", ";", "}"]

///|
pub struct Cursor {
  priv tokens : Array[Token]
  priv mut pos : Int32
  priv found : Array[@declaration.Declaration]
}

///|
pub fn Cursor::new(tokens : Array[Token]) -> Cursor {
  { tokens, pos: 0, found: [], }
}

///|
pub fn Cursor::is_done(self : Cursor) -> Bool {
  self.pos >= self.tokens.length()
}

///|
pub fn Cursor::at(self : Cursor, offset : Int32) -> Token? {
  let index = self.pos + offset
  if index >= 0 && index < self.tokens.length() {
    Some(self.tokens[index])
  } else {
    None
  }
}

///|
pub fn Cursor::next_is(self : Cursor, offset : Int32, text : String) -> Bool {
  match self.at(offset) {
    Some(t) => t.text == text
    None => false
  }
}

///|
pub fn Cursor::next_is_word(self : Cursor, offset : Int32) -> Bool {
  match self.at(offset) {
    Some(t) => t.is_word
    None => false
  }
}

///|
pub fn Cursor::step(self : Cursor) -> Unit {
  self.pos += 1
}

///|
pub fn Cursor::advance(self : Cursor, count : Int32) -> Unit {
  self.pos += count
}

///|
pub fn Cursor::declarations(self : Cursor) -> Array[@declaration.Declaration] {
  self.found.copy()
}

///|
fn is_open(text : String) -> Bool {
  text == "(" || text == "[" || text == "{" || text == "<"
}

///|
fn is_close(text : String) -> Bool {
  text == ")" || text == "]" || text == "}" || text == ">"
}

///|
pub fn Cursor::skip_angle_brackets(self : Cursor) -> Unit {
  if !self.next_is(0, "<") {
    return
  }
  let mut depth = 0
  while self.pos < self.tokens.length() {
    let text = self.tokens[self.pos].text
    if text == "<" {
      depth += 1
    } else if text == ">" {
      depth -= 1
    }
    self.pos += 1
    if depth == 0 {
      break
    }
  }
}

///|
pub fn Cursor::skip_group(self : Cursor) -> Unit {
  let mut depth = 0
  while self.pos < self.tokens.length() {
    let text = self.tokens[self.pos].text
    if text == "(" || text == "[" || text == "{" {
      depth += 1
    } else if text == ")" || text == "]" || text == "}" {
      depth -= 1
    }
    self.pos += 1
    if depth <= 0 {
      break
    }
  }
}

///|
pub fn Cursor::read_type_after(
  self : Cursor,
  marker : String,
  stop_words~ : Array[String],
) -> String? {
  if !self.next_is(0, marker) {
    return None
  }
  self.pos += 1
  let line = match self.at(0) {
    Some(t) => t.line
    None => return None
  }
  let buffer = StringBuilder()
  let mut depth = 0
  let mut previous_is_word = false
  while self.pos < self.tokens.length() {
    let token = self.tokens[self.pos]
    let text = token.text
    if depth == 0 &&
      (
        token.line != line ||
        type_terminators.contains(text) ||
        stop_words.contains(text)
      ) {
      break
    }
    if is_open(text) {
      depth += 1
    } else if is_close(text) {
      depth -= 1
    }
    if previous_is_word && token.is_word {
      buffer.write_char(' ')
    }
    buffer.write_string(text)
    previous_is_word = token.is_word
    self.pos += 1
  }
  let result = buffer.to_string()
  if result.is_empty() {
    None
  } else {
    Some(result)
  }
}

///|
pub fn Cursor::read_type(self : Cursor, stop_words~ : Array[String]) -> String? {
  self.read_type_after(":", stop_words~)
}

///|
pub fn Cursor::preceding(
  self : Cursor,
  skip~ : Int32,
  stop_at~ : Array[String],
) -> Array[Token] {
  let collected : Array[Token] = []
  let mut index = self.pos - skip
  while index >= 0 && !stop_at.contains(self.tokens[index].text) {
    collected.push(self.tokens[index])
    index -= 1
  }
  collected.rev()
}

///|
pub fn Cursor::count(self : Cursor) -> Int32 {
  self.found.length()
}

///|
fn build(
  token : Token,
  kind : @declaration.Kind,
  type_annotation : String?,
) -> @declaration.Declaration {
  match type_annotation {
    Some(t) =>
      @declaration.Declaration::new(
        token.text,
        kind,
        token.line,
        token.column,
        type_annotation=normalize_type(t),
      )
    None =>
      @declaration.Declaration::new(token.text, kind, token.line, token.column)
  }
}

///|
pub fn Cursor::record(
  self : Cursor,
  token : Token,
  kind : @declaration.Kind,
  type_annotation : String?,
) -> Unit {
  self.found.push(build(token, kind, type_annotation))
}

///|
pub fn Cursor::record_at(
  self : Cursor,
  index : Int32,
  token : Token,
  kind : @declaration.Kind,
  type_annotation : String?,
) -> Unit {
  self.found.insert(index, build(token, kind, type_annotation))
}

///|
fn is_boolean_word(word : String) -> Bool {
  word == "Boolean" || word == "Bool" || word == "bool" || word == "boolean"
}

///|
pub fn normalize_type(annotation : String) -> String {
  let mut body = annotation
  let mut nullable = false
  if body.has_prefix("?") {
    body = body.exact_view(start=1).to_owned()
    nullable = true
  }
  if body.has_suffix("?") || body.has_suffix("!") {
    body = body.exact_view(end=body.length() - 1).to_owned()
    nullable = true
  }
  let parts : Array[String] = []
  let current = StringBuilder()
  for c in body {
    if c == '|' {
      parts.push(current.to_string())
      current.reset()
    } else {
      current.write_char(c)
    }
  }
  parts.push(current.to_string())
  let non_null = parts.filter(fn(part) { part != "null" })
  if non_null.length() != parts.length() {
    nullable = true
  }
  if non_null.length() == 1 && is_boolean_word(non_null[0]) {
    if nullable {
      "Boolean?"
    } else {
      "Boolean"
    }
  } else {
    annotation
  }
}

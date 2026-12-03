///|
let type_terminators : Array[String] = ["=", ",", ")", "{", ";", "}"]

///|
fn is_open(text : String) -> Bool {
  text == "(" || text == "[" || text == "{" || text == "<"
}

///|
fn is_close(text : String) -> Bool {
  text == ")" || text == "]" || text == "}" || text == ">"
}

///|
priv struct Cursor {
  tokens : Array[Token]
  mut pos : Int32
  found : Array[@declaration.Declaration]
}

///|
fn Cursor::at(self : Cursor, offset : Int32) -> Token? {
  let index = self.pos + offset
  if index >= 0 && index < self.tokens.length() {
    Some(self.tokens[index])
  } else {
    None
  }
}

///|
fn Cursor::next_is(self : Cursor, offset : Int32, text : String) -> Bool {
  match self.at(offset) {
    Some(t) => (!t.is_word && t.text == text) || (t.is_word && t.text == text)
    None => false
  }
}

///|
fn Cursor::skip_angle_brackets(self : Cursor) -> Unit {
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
fn Cursor::read_type(self : Cursor, stop_words : Array[String]) -> String? {
  if !self.next_is(0, ":") {
    return None
  }
  self.pos += 1
  let line = match self.at(0) {
    Some(t) => t.line
    None => return None
  }
  let buffer = StringBuilder()
  let mut depth = 0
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
    buffer.write_string(text)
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
fn Cursor::skip_group(self : Cursor) -> Unit {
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
fn Cursor::record(
  self : Cursor,
  token : Token,
  kind : @declaration.Kind,
  type_annotation : String?,
) -> Unit {
  let declaration = match type_annotation {
    Some(t) =>
      @declaration.Declaration::new(
        token.text,
        kind,
        token.line,
        token.column,
        type_annotation=t,
      )
    None =>
      @declaration.Declaration::new(token.text, kind, token.line, token.column)
  }
  self.found.push(declaration)
}

///|
fn Cursor::scan_parameters(self : Cursor) -> Unit {
  if !self.next_is(0, "(") {
    return
  }
  self.pos += 1
  let mut depth = 1
  let mut at_start = true
  while self.pos < self.tokens.length() && depth > 0 {
    let token = self.tokens[self.pos]
    if depth == 1 && at_start {
      if token.text == "@" {
        self.pos += 1
        if self.at(0).map(fn(t) { t.is_word }).unwrap_or(false) {
          self.pos += 1
        }
        if self.next_is(0, "(") {
          self.skip_group()
        }
        continue
      }
      if token.is_word && self.next_is(1, ":") {
        self.pos += 1
        self.record(token, Parameter, self.read_type(["by"]))
        at_start = false
        continue
      }
      if !token.is_word {
        at_start = false
      }
    }
    if token.text == "," && depth == 1 {
      at_start = true
    } else if token.text == "(" || token.text == "[" || token.text == "{" {
      depth += 1
    } else if token.text == ")" || token.text == "]" || token.text == "}" {
      depth -= 1
    }
    self.pos += 1
  }
}

///|
fn Cursor::scan_property(self : Cursor) -> Unit {
  self.skip_angle_brackets()
  if self.next_is(0, "(") {
    self.pos += 1
    while self.pos < self.tokens.length() && !self.next_is(0, ")") {
      let token = self.tokens[self.pos]
      self.pos += 1
      if token.is_word {
        self.record(token, Variable, self.read_type([]))
      }
    }
    return
  }
  let mut name = match self.at(0) {
    Some(t) if t.is_word => t
    _ => return
  }
  self.pos += 1
  self.skip_angle_brackets()
  while self.next_is(0, ".") {
    match self.at(1) {
      Some(t) if t.is_word => {
        name = t
        self.pos += 2
        self.skip_angle_brackets()
      }
      _ => break
    }
  }
  self.record(name, Variable, self.read_type(["by", "get", "set"]))
}

///|
fn Cursor::scan_function(self : Cursor) -> Unit {
  if self.at(0).map(fn(t) { t.text == "interface" }).unwrap_or(false) {
    return
  }
  self.skip_angle_brackets()
  let mut name : Token? = None
  while true {
    match self.at(0) {
      Some(t) if t.is_word => {
        self.pos += 1
        self.skip_angle_brackets()
        if self.next_is(0, ".") {
          self.pos += 1
        } else {
          name = Some(t)
          break
        }
      }
      _ => break
    }
  }
  let index = self.found.length()
  self.scan_parameters()
  let return_type = self.read_type(["where"])
  match name {
    Some(t) => {
      let declaration = match return_type {
        Some(r) =>
          @declaration.Declaration::new(
            t.text,
            Function,
            t.line,
            t.column,
            type_annotation=r,
          )
        None =>
          @declaration.Declaration::new(t.text, Function, t.line, t.column)
      }
      self.found.insert(index, declaration)
    }
    None => ()
  }
}

///|
fn Cursor::scan_type(self : Cursor, kind : @declaration.Kind) -> Unit {
  match self.at(0) {
    Some(t) if t.is_word => {
      self.pos += 1
      self.record(t, kind, None)
      self.skip_angle_brackets()
      self.scan_parameters()
    }
    _ => ()
  }
}

///|
pub fn scan(source : String) -> Array[@declaration.Declaration] {
  let cursor = { tokens: tokenize(source), pos: 0, found: [], }
  while cursor.pos < cursor.tokens.length() {
    let token = cursor.tokens[cursor.pos]
    cursor.pos += 1
    if !token.is_word || cursor.next_is(-2, "::") {
      continue
    }
    match token.text {
      "val" | "var" => cursor.scan_property()
      "fun" => cursor.scan_function()
      "class" => cursor.scan_type(Class)
      "object" => cursor.scan_type(Object)
      "interface" => cursor.scan_type(Interface)
      _ => ()
    }
  }
  cursor.found
}

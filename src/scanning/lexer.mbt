///|
pub struct Lexer {
  priv chars : Array[Char]
  priv mut pos : Int32
  priv mut line : Int32
  priv mut line_start : Int32
  priv tokens : Array[Token]
}

///|
pub fn Lexer::new(source : String) -> Lexer {
  { chars: source.to_array(), pos: 0, line: 1, line_start: 0, tokens: [], }
}

///|
pub fn Lexer::is_done(self : Lexer) -> Bool {
  self.pos >= self.chars.length()
}

///|
pub fn Lexer::position(self : Lexer) -> Int32 {
  self.pos
}

///|
pub fn Lexer::peek(self : Lexer, offset : Int32) -> Char {
  let index = self.pos + offset
  if index >= 0 && index < self.chars.length() {
    self.chars[index]
  } else {
    '\u{0}'
  }
}

///|
pub fn Lexer::current(self : Lexer) -> Char {
  self.peek(0)
}

///|
pub fn Lexer::starts_with(self : Lexer, text : String) -> Bool {
  let expected = text.to_array()
  for i in 0..<expected.length() {
    if self.peek(i) != expected[i] || self.pos + i >= self.chars.length() {
      return false
    }
  }
  true
}

///|
pub fn Lexer::step(self : Lexer) -> Unit {
  self.advance(1)
}

///|
pub fn Lexer::advance(self : Lexer, count : Int32) -> Unit {
  for _ in 0..<count {
    if self.pos >= self.chars.length() {
      return
    }
    if self.chars[self.pos] == '\n' {
      self.line += 1
      self.line_start = self.pos + 1
    }
    self.pos += 1
  }
}

///|
pub fn Lexer::slice(self : Lexer, start : Int32, end : Int32) -> String {
  String::from_array(self.chars[start:end])
}

///|
pub fn Lexer::emit(
  self : Lexer,
  text : String,
  is_word : Bool,
  start : Int32,
) -> Unit {
  self.tokens.push(
    Token::new(text, is_word, self.line, start - self.line_start + 1),
  )
}

///|
pub fn Lexer::emit_span(self : Lexer, is_word : Bool, start : Int32) -> Unit {
  self.emit(self.slice(start, self.pos), is_word, start)
}

///|
pub fn Lexer::tokens(self : Lexer) -> Array[Token] {
  self.tokens.copy()
}

///|
pub fn Lexer::skip_line_comment(self : Lexer) -> Unit {
  while !self.is_done() && self.current() != '\n' {
    self.step()
  }
}

///|
pub fn Lexer::skip_block_comment(self : Lexer, nested~ : Bool) -> Unit {
  let mut depth = 1
  self.advance(2)
  while !self.is_done() && depth > 0 {
    if nested && self.starts_with("/*") {
      depth += 1
      self.advance(2)
    } else if self.starts_with("*/") {
      depth -= 1
      self.advance(2)
    } else {
      self.step()
    }
  }
}

///|
pub fn Lexer::skip_delimited(self : Lexer, delimiter : String) -> Unit {
  self.advance(delimiter.length())
  while !self.is_done() && !self.starts_with(delimiter) {
    self.step()
  }
  self.advance(delimiter.length())
}

///|
pub fn Lexer::skip_quoted(
  self : Lexer,
  quote : Char,
  interpolation~ : String,
  nest_open~ : Char,
  nest_close~ : Char,
  multiline~ : Bool,
) -> Unit {
  self.step()
  let mut depth = 0
  while !self.is_done() {
    let c = self.current()
    if interpolation != "" && self.starts_with(interpolation) {
      depth += 1
      self.advance(interpolation.length())
    } else if c == '\\' {
      self.advance(2)
    } else if depth > 0 && c == quote {
      self.skip_quoted(
        quote,
        interpolation~,
        nest_open~,
        nest_close~,
        multiline~,
      )
    } else if depth > 0 && c == nest_open {
      depth += 1
      self.step()
    } else if depth > 0 && c == nest_close {
      depth -= 1
      self.step()
    } else if depth == 0 && c == quote {
      self.step()
      break
    } else if depth == 0 && !multiline && c == '\n' {
      break
    } else {
      self.step()
    }
  }
}

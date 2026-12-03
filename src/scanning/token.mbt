///|
pub struct Token {
  priv text : String
  priv is_word : Bool
  priv line : Int32
  priv column : Int32
}

///|
pub fn Token::new(
  text : String,
  is_word : Bool,
  line : Int32,
  column : Int32,
) -> Token {
  { text, is_word, line, column, }
}

///|
pub fn Token::text(self : Token) -> String {
  self.text
}

///|
pub fn Token::is_word(self : Token) -> Bool {
  self.is_word
}

///|
pub fn Token::line(self : Token) -> Int32 {
  self.line
}

///|
pub fn Token::column(self : Token) -> Int32 {
  self.column
}

///|
pub fn is_word_start(c : Char) -> Bool {
  c == '_' ||
  (c >= 'a' && c <= 'z') ||
  (c >= 'A' && c <= 'Z') ||
  c.to_int() > 127
}

///|
pub fn is_word_part(c : Char) -> Bool {
  is_word_start(c) || (c >= '0' && c <= '9')
}

///|
pub fn is_digit(c : Char) -> Bool {
  c >= '0' && c <= '9'
}

///|
priv struct Token {
  text : String
  is_word : Bool
  line : Int32
  column : Int32
}

///|
fn is_word_start(c : Char) -> Bool {
  c == '_' ||
  (c >= 'a' && c <= 'z') ||
  (c >= 'A' && c <= 'Z') ||
  c.to_int() > 127
}

///|
fn is_word_part(c : Char) -> Bool {
  is_word_start(c) || (c >= '0' && c <= '9')
}

///|
fn tokenize(source : String) -> Array[Token] {
  let chars = source.to_array()
  let n = chars.length()
  let tokens : Array[Token] = []
  let mut i = 0
  let mut line = 1
  let mut line_start = 0
  fn peek(at : Int32) -> Char {
    if at < n {
      chars[at]
    } else {
      '\u{0}'
    }
  }

  while i < n {
    let c = chars[i]
    if c == '\n' {
      i += 1
      line += 1
      line_start = i
    } else if c == ' ' || c == '\t' || c == '\r' {
      i += 1
    } else if c == '/' && peek(i + 1) == '/' {
      while i < n && chars[i] != '\n' {
        i += 1
      }
    } else if c == '/' && peek(i + 1) == '*' {
      let mut depth = 1
      i += 2
      while i < n && depth > 0 {
        if chars[i] == '\n' {
          line += 1
          line_start = i + 1
          i += 1
        } else if chars[i] == '/' && peek(i + 1) == '*' {
          depth += 1
          i += 2
        } else if chars[i] == '*' && peek(i + 1) == '/' {
          depth -= 1
          i += 2
        } else {
          i += 1
        }
      }
    } else if c == '"' && peek(i + 1) == '"' && peek(i + 2) == '"' {
      i += 3
      while i < n &&
            !(chars[i] == '"' && peek(i + 1) == '"' && peek(i + 2) == '"') {
        if chars[i] == '\n' {
          line += 1
          line_start = i + 1
        }
        i += 1
      }
      i += 3
    } else if c == '"' {
      i += 1
      let mut braces = 0
      while i < n {
        let d = chars[i]
        if d == '\\' {
          i += 2
          continue
        }
        if d == '$' && peek(i + 1) == '{' {
          braces += 1
          i += 2
          continue
        }
        if braces > 0 && d == '}' {
          braces -= 1
        } else if braces == 0 && (d == '"' || d == '\n') {
          break
        }
        i += 1
      }
      i += 1
    } else if c == '\'' {
      i += 1
      while i < n && chars[i] != '\'' && chars[i] != '\n' {
        i += if chars[i] == '\\' { 2 } else { 1 }
      }
      i += 1
    } else if c == '`' {
      let start = i + 1
      let column = i - line_start + 1
      i += 1
      while i < n && chars[i] != '`' && chars[i] != '\n' {
        i += 1
      }
      let text = String::from_array(chars[start:i])
      tokens.push({ text, is_word: true, line, column: column + 1, })
      i += 1
    } else if c >= '0' && c <= '9' {
      let start = i
      while i < n && is_word_part(chars[i]) {
        i += 1
      }
      let text = String::from_array(chars[start:i])
      tokens.push({
        text,
        is_word: false,
        line,
        column: start - line_start + 1,
      })
    } else if is_word_start(c) {
      let start = i
      while i < n && is_word_part(chars[i]) {
        i += 1
      }
      let text = String::from_array(chars[start:i])
      tokens.push({ text, is_word: true, line, column: start - line_start + 1, })
    } else if c == ':' && peek(i + 1) == ':' {
      tokens.push({
        text: "::",
        is_word: false,
        line,
        column: i - line_start + 1,
      })
      i += 2
    } else if c == '-' && peek(i + 1) == '>' {
      tokens.push({
        text: "->",
        is_word: false,
        line,
        column: i - line_start + 1,
      })
      i += 2
    } else {
      tokens.push({
        text: c.to_string(),
        is_word: false,
        line,
        column: i - line_start + 1,
      })
      i += 1
    }
  }
  tokens
}

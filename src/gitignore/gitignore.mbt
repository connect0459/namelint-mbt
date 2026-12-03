///|
#derive(Eq, Debug)
pub(all) enum Verdict {
  Ignored
  Allowed
  NoMatch
}

///|
priv enum Token {
  Literal(Char)
  AnyChar
  AnyRun
  Class(Array[(Char, Char)], Bool)
}

///|
priv enum Segment {
  DoubleStar
  Tokens(Array[Token])
}

///|
priv struct Pattern {
  segments : Array[Segment]
  negated : Bool
  dir_only : Bool
  anchored : Bool
}

///|
pub struct Rules {
  priv patterns : Array[Pattern]
}

///|
fn tokenize(text : String) -> Array[Token] {
  let chars = text.to_array()
  let tokens : Array[Token] = []
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c == '\\' {
      if i + 1 < chars.length() {
        tokens.push(Literal(chars[i + 1]))
        i += 2
      } else {
        tokens.push(Literal(c))
        i += 1
      }
    } else if c == '*' {
      if !(tokens.length() > 0 && tokens[tokens.length() - 1] is AnyRun) {
        tokens.push(AnyRun)
      }
      i += 1
    } else if c == '?' {
      tokens.push(AnyChar)
      i += 1
    } else if c == '[' {
      match parse_class(chars, i) {
        Some((token, next)) => {
          tokens.push(token)
          i = next
        }
        None => {
          tokens.push(Literal(c))
          i += 1
        }
      }
    } else {
      tokens.push(Literal(c))
      i += 1
    }
  }
  tokens
}

///|
fn parse_class(chars : Array[Char], start : Int32) -> (Token, Int32)? {
  let mut i = start + 1
  let mut negated = false
  if i < chars.length() && (chars[i] == '!' || chars[i] == '^') {
    negated = true
    i += 1
  }
  let ranges : Array[(Char, Char)] = []
  let mut first = true
  while i < chars.length() {
    let mut c = chars[i]
    if c == ']' && !first {
      return Some((Class(ranges, negated), i + 1))
    }
    first = false
    if c == '\\' && i + 1 < chars.length() {
      i += 1
      c = chars[i]
    }
    if i + 2 < chars.length() && chars[i + 1] == '-' && chars[i + 2] != ']' {
      ranges.push((c, chars[i + 2]))
      i += 3
    } else {
      ranges.push((c, c))
      i += 1
    }
  }
  None
}

///|
fn parse_line(raw : String) -> Pattern? {
  let chars = raw.to_array()
  let mut end = chars.length()
  if end > 0 && chars[end - 1] == '\r' {
    end -= 1
  }
  while end > 0 && chars[end - 1] == ' ' && !(end > 1 && chars[end - 2] == '\\') {
    end -= 1
  }
  if end == 0 || chars[0] == '#' {
    return None
  }
  let mut start = 0
  let mut negated = false
  if chars[0] == '!' {
    negated = true
    start = 1
  }
  let mut dir_only = false
  if end > start && chars[end - 1] == '/' {
    dir_only = true
    end -= 1
  }
  if end <= start {
    return None
  }
  let body = String::from_array(chars[start:end])
  let anchored = body.contains("/")
  let segments : Array[Segment] = []
  let current = StringBuilder()
  let flush = fn() {
    let text = current.to_string()
    current.reset()
    if text == "**" {
      segments.push(DoubleStar)
    } else if !text.is_empty() {
      segments.push(Tokens(tokenize(text)))
    }
  }
  for c in body {
    if c == '/' {
      flush()
    } else {
      current.write_char(c)
    }
  }
  flush()
  if segments.is_empty() {
    return None
  }
  Some({ segments, negated, dir_only, anchored, })
}

///|
pub fn Rules::parse(text : String) -> Rules {
  let patterns : Array[Pattern] = []
  for line in text.split("\n") {
    match parse_line(line.to_owned()) {
      Some(pattern) => patterns.push(pattern)
      None => ()
    }
  }
  { patterns, }
}

///|
fn in_class(ranges : Array[(Char, Char)], c : Char) -> Bool {
  ranges.iter().any(fn(range) { c >= range.0 && c <= range.1 })
}

///|
fn could_match(tokens : Array[Token], chars : Array[Char]) -> Bool {
  let mut minimum = 0
  for token in tokens {
    match token {
      AnyRun => ()
      _ => minimum += 1
    }
  }
  if chars.length() < minimum {
    return false
  }
  match tokens.get(0) {
    Some(Literal(c)) => chars.length() > 0 && chars[0] == c
    _ => true
  }
}

///|
fn match_tokens(
  tokens : Array[Token],
  ti : Int32,
  chars : Array[Char],
  ci : Int32,
) -> Bool {
  if ti == tokens.length() {
    return ci == chars.length()
  }
  match tokens[ti] {
    Literal(c) =>
      ci < chars.length() &&
      chars[ci] == c &&
      match_tokens(tokens, ti + 1, chars, ci + 1)
    AnyChar =>
      ci < chars.length() && match_tokens(tokens, ti + 1, chars, ci + 1)
    AnyRun => {
      for k in ci..<=chars.length() {
        if match_tokens(tokens, ti + 1, chars, k) {
          return true
        }
      }
      false
    }
    Class(ranges, negated) =>
      ci < chars.length() &&
      in_class(ranges, chars[ci]) != negated &&
      match_tokens(tokens, ti + 1, chars, ci + 1)
  }
}

///|
fn match_segments(
  segments : Array[Segment],
  si : Int32,
  parts : Array[Array[Char]],
  pi : Int32,
) -> Bool {
  if si == segments.length() {
    return pi == parts.length()
  }
  match segments[si] {
    DoubleStar =>
      if si == segments.length() - 1 {
        pi < parts.length()
      } else {
        for k in pi..<=parts.length() {
          if match_segments(segments, si + 1, parts, k) {
            return true
          }
        }
        false
      }
    Tokens(tokens) =>
      pi < parts.length() &&
      could_match(tokens, parts[pi]) &&
      match_tokens(tokens, 0, parts[pi], 0) &&
      match_segments(segments, si + 1, parts, pi + 1)
  }
}

///|
fn Pattern::matches(
  self : Pattern,
  parts : Array[Array[Char]],
  is_dir : Bool,
) -> Bool {
  if self.dir_only && !is_dir {
    return false
  }
  if parts.is_empty() {
    return false
  }
  if self.anchored {
    return match_segments(self.segments, 0, parts, 0)
  }
  match self.segments[0] {
    DoubleStar => true
    Tokens(tokens) => {
      let name = parts[parts.length() - 1]
      could_match(tokens, name) && match_tokens(tokens, 0, name, 0)
    }
  }
}

///|
pub fn Rules::verdict(
  self : Rules,
  path : String,
  is_dir~ : Bool = false,
) -> Verdict {
  let parts : Array[Array[Char]] = []
  for part in path.split("/") {
    if !part.is_empty() {
      parts.push(part.to_owned().to_array())
    }
  }
  let mut result = NoMatch
  for pattern in self.patterns {
    if pattern.matches(parts, is_dir) {
      result = if pattern.negated { Allowed } else { Ignored }
    }
  }
  result
}

///|
pub fn Rules::verdict_in_tree(self : Rules, path : String) -> Verdict {
  let parts : Array[String] = []
  for part in path.split("/") {
    if !part.is_empty() {
      parts.push(part.to_owned())
    }
  }
  let mut result = NoMatch
  for length in 1..<=parts.length() {
    let prefix = parts[:length]
      .iter()
      .fold(init="", fn(acc, part) {
        if acc.is_empty() {
          part
        } else {
          acc + "/" + part
        }
      })
    match self.verdict(prefix, is_dir=length < parts.length()) {
      NoMatch => ()
      decided => result = decided
    }
  }
  result
}

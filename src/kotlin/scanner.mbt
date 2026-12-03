///|
fn scan_parameters(cursor : @scanning.Cursor) -> Unit {
  if !cursor.next_is(0, "(") {
    return
  }
  cursor.step()
  let mut depth = 1
  let mut at_start = true
  while !cursor.is_done() && depth > 0 {
    let token = cursor.at(0).unwrap()
    if depth == 1 && at_start {
      if token.text() == "@" {
        cursor.step()
        if cursor.next_is_word(0) {
          cursor.step()
        }
        if cursor.next_is(0, "(") {
          cursor.skip_group()
        }
        continue
      }
      if token.is_word() && cursor.next_is(1, ":") {
        cursor.step()
        cursor.record(token, Parameter, cursor.read_type(stop_words=["by"]))
        at_start = false
        continue
      }
      if !token.is_word() {
        at_start = false
      }
    }
    let text = token.text()
    if text == "," && depth == 1 {
      at_start = true
    } else if text == "(" || text == "[" || text == "{" {
      depth += 1
    } else if text == ")" || text == "]" || text == "}" {
      depth -= 1
    }
    cursor.step()
  }
}

///|
fn scan_property(cursor : @scanning.Cursor) -> Unit {
  cursor.skip_angle_brackets()
  if cursor.next_is(0, "(") {
    cursor.step()
    while !cursor.is_done() && !cursor.next_is(0, ")") {
      let token = cursor.at(0).unwrap()
      cursor.step()
      if token.is_word() {
        cursor.record(token, Variable, cursor.read_type(stop_words=[]))
      }
    }
    return
  }
  let mut name = match cursor.at(0) {
    Some(t) if t.is_word() => t
    _ => return
  }
  cursor.step()
  cursor.skip_angle_brackets()
  while cursor.next_is(0, ".") {
    match cursor.at(1) {
      Some(t) if t.is_word() => {
        name = t
        cursor.advance(2)
        cursor.skip_angle_brackets()
      }
      _ => break
    }
  }
  cursor.record(
    name,
    Variable,
    cursor.read_type(stop_words=["by", "get", "set"]),
  )
}

///|
fn scan_function(cursor : @scanning.Cursor) -> Unit {
  if cursor.next_is(0, "interface") {
    return
  }
  cursor.skip_angle_brackets()
  let mut name : @scanning.Token? = None
  while true {
    match cursor.at(0) {
      Some(t) if t.is_word() => {
        cursor.step()
        cursor.skip_angle_brackets()
        if cursor.next_is(0, ".") {
          cursor.step()
        } else {
          name = Some(t)
          break
        }
      }
      _ => break
    }
  }
  let index = cursor.count()
  scan_parameters(cursor)
  let return_type = cursor.read_type(stop_words=["where"])
  match name {
    Some(t) => cursor.record_at(index, t, Function, return_type)
    None => ()
  }
}

///|
fn scan_type(cursor : @scanning.Cursor, kind : @declaration.Kind) -> Unit {
  match cursor.at(0) {
    Some(t) if t.is_word() => {
      cursor.step()
      cursor.record(t, kind, None)
      cursor.skip_angle_brackets()
      scan_parameters(cursor)
    }
    _ => ()
  }
}

///|
pub fn scan(source : String) -> Array[@declaration.Declaration] {
  let cursor = @scanning.Cursor::new(tokenize(source))
  while !cursor.is_done() {
    let token = cursor.at(0).unwrap()
    cursor.step()
    if !token.is_word() || cursor.next_is(-2, "::") {
      continue
    }
    match token.text() {
      "val" | "var" => scan_property(cursor)
      "fun" => scan_function(cursor)
      "class" => scan_type(cursor, Class)
      "object" => scan_type(cursor, Object)
      "interface" => scan_type(cursor, Interface)
      _ => ()
    }
  }
  cursor.declarations()
}

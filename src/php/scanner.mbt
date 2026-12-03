///|
let modifiers : Array[String] = [
  "public", "private", "protected", "static", "readonly", "var", "final", "abstract",
]

///|
fn append_type(buffer : StringBuilder, token : @scanning.Token) -> Unit {
  buffer.write_string(token.text())
}

///|
fn type_of(buffer : StringBuilder) -> String? {
  let text = buffer.to_string()
  if text.is_empty() {
    None
  } else {
    Some(text)
  }
}

///|
fn scan_parameters(cursor : @scanning.Cursor) -> Unit {
  if !cursor.next_is(0, "(") {
    return
  }
  cursor.step()
  let mut depth = 1
  let mut at_start = true
  let buffer = StringBuilder()
  while !cursor.is_done() && depth > 0 {
    let token = cursor.at(0).unwrap()
    let text = token.text()
    if depth == 1 && at_start {
      if text == "#" {
        cursor.step()
        if cursor.next_is(0, "[") {
          cursor.skip_group()
        }
        continue
      }
      if text == "$" && cursor.next_is_word(1) {
        let name = cursor.at(1).unwrap()
        cursor.advance(2)
        cursor.record(name, Parameter, type_of(buffer))
        buffer.reset()
        at_start = false
        continue
      }
      if text != "," &&
        text != ")" &&
        text != "&" &&
        text != "..." &&
        !modifiers.contains(text) {
        append_type(buffer, token)
      }
    }
    if text == "," && depth == 1 {
      at_start = true
      buffer.reset()
    } else if text == "(" || text == "[" || text == "{" {
      depth += 1
    } else if text == ")" || text == "]" || text == "}" {
      depth -= 1
    }
    cursor.step()
  }
}

///|
fn scan_function(cursor : @scanning.Cursor, named~ : Bool) -> Unit {
  if cursor.next_is(0, "&") {
    cursor.step()
  }
  let name = if named && cursor.next_is_word(0) {
    let token = cursor.at(0).unwrap()
    cursor.step()
    Some(token)
  } else {
    None
  }
  let index = cursor.count()
  scan_parameters(cursor)
  if cursor.next_is(0, "use") {
    cursor.step()
    cursor.skip_group()
  }
  let return_type = cursor.read_type(stop_words=["=>"])
  match name {
    Some(token) => cursor.record_at(index, token, Function, return_type)
    None => ()
  }
}

///|
fn scan_constants(cursor : @scanning.Cursor) -> Unit {
  while true {
    let name = if cursor.next_is_word(0) && cursor.next_is(1, "=") {
      cursor.at(0)
    } else if cursor.next_is_word(0) &&
      cursor.next_is_word(1) &&
      cursor.next_is(2, "=") {
      cursor.at(1)
    } else {
      None
    }
    match name {
      Some(token) => cursor.record(token, Constant, None)
      None => return
    }
    let mut depth = 0
    while !cursor.is_done() {
      let text = cursor.at(0).unwrap().text()
      if depth == 0 && (text == "," || text == ";") {
        break
      }
      if text == "(" || text == "[" || text == "{" {
        depth += 1
      } else if text == ")" || text == "]" || text == "}" {
        depth -= 1
      }
      cursor.step()
    }
    if cursor.next_is(0, ",") {
      cursor.step()
    } else {
      return
    }
  }
}

///|
fn property_type(cursor : @scanning.Cursor) -> String? {
  let buffer = StringBuilder()
  let before = cursor.preceding(skip=2, stop_at=[";", "{", "}", "]", ","])
  for token in before {
    if !modifiers.contains(token.text()) {
      append_type(buffer, token)
    }
  }
  type_of(buffer)
}

///|
fn scan_type_name(cursor : @scanning.Cursor, kind : @declaration.Kind) -> Bool {
  match cursor.at(0) {
    Some(t) if t.is_word() && t.text() != "extends" && t.text() != "implements" => {
      cursor.step()
      cursor.record(t, kind, None)
      true
    }
    _ => false
  }
}

///|
pub fn scan(source : String) -> Array[@declaration.Declaration] {
  let cursor = @scanning.Cursor::new(tokenize(source))
  let bodies : Array[(Int32, Bool)] = []
  let mut depth = 0
  let mut pending : Bool? = None
  while !cursor.is_done() {
    let token = cursor.at(0).unwrap()
    cursor.step()
    let text = token.text()
    let in_class_body = bodies.length() > 0 &&
      bodies[bodies.length() - 1].0 == depth
    if !token.is_word() {
      if text == "{" {
        depth += 1
        match pending {
          Some(is_enum) => {
            bodies.push((depth, is_enum))
            pending = None
          }
          None => ()
        }
      } else if text == "}" {
        if in_class_body {
          ignore(bodies.pop())
        }
        depth -= 1
      } else if text == "$" && in_class_body && cursor.next_is_word(0) {
        let type_annotation = property_type(cursor)
        let name = cursor.at(0).unwrap()
        cursor.step()
        cursor.record(name, Variable, type_annotation)
      }
      continue
    }
    if cursor.next_is(-2, "$") ||
      cursor.next_is(-2, "::") ||
      cursor.next_is(-2, "->") {
      continue
    }
    match text {
      "class" =>
        if cursor.next_is(-2, "new") {
          pending = Some(false)
        } else if scan_type_name(cursor, Class) {
          pending = Some(false)
        }
      "interface" =>
        if scan_type_name(cursor, Interface) {
          pending = Some(false)
        }
      "trait" => if scan_type_name(cursor, Trait) { pending = Some(false) }
      "enum" =>
        if cursor.next_is_word(0) &&
          (
            cursor.next_is(1, "{") ||
            cursor.next_is(1, ":") ||
            cursor.next_is(1, "implements")
          ) &&
          scan_type_name(cursor, Enum) {
          pending = Some(true)
        }
      "function" =>
        if !cursor.next_is(-2, "use") {
          scan_function(cursor, named=true)
        }
      "fn" => scan_function(cursor, named=false)
      "const" => if !cursor.next_is(-2, "use") { scan_constants(cursor) }
      "case" =>
        if in_class_body &&
          bodies[bodies.length() - 1].1 &&
          cursor.next_is_word(0) {
          cursor.record(cursor.at(0).unwrap(), EnumCase, None)
          cursor.step()
        }
      _ => ()
    }
  }
  cursor.declarations()
}

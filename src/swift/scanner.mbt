///|
let member_modifiers : Array[String] = [
  "func", "var", "let", "subscript", "init", "deinit", "final", "override", "static",
  "private", "fileprivate", "internal", "public", "open", "required", "convenience",
  "lazy", "dynamic", "nonisolated", "mutating", "async",
]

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
      if token.is_word() && cursor.next_is(1, ":") {
        cursor.advance(1)
        record_parameter(cursor, token)
        at_start = false
        continue
      }
      if token.is_word() && cursor.next_is_word(1) && cursor.next_is(2, ":") {
        let internal = cursor.at(1).unwrap()
        cursor.advance(2)
        record_parameter(cursor, internal)
        at_start = false
        continue
      }
      at_start = false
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
fn record_parameter(cursor : @scanning.Cursor, name : @scanning.Token) -> Unit {
  let type_annotation = cursor.read_type(stop_words=[])
  if name.text() != "_" {
    cursor.record(name, Parameter, type_annotation)
  }
}

///|
fn scan_binding(cursor : @scanning.Cursor) -> Unit {
  if cursor.next_is(0, "(") {
    cursor.step()
    while !cursor.is_done() && !cursor.next_is(0, ")") {
      let token = cursor.at(0).unwrap()
      cursor.step()
      if token.is_word() && token.text() != "_" {
        cursor.record(token, Variable, cursor.read_type(stop_words=[]))
      }
    }
    return
  }
  match cursor.at(0) {
    Some(t) if t.is_word() => {
      cursor.step()
      let type_annotation = cursor.read_type(stop_words=[])
      if t.text() != "_" {
        cursor.record(t, Variable, type_annotation)
      }
    }
    _ => ()
  }
}

///|
fn scan_function(cursor : @scanning.Cursor) -> Unit {
  let name = match cursor.at(0) {
    Some(t) if t.is_word() => t
    _ => return
  }
  cursor.step()
  cursor.skip_angle_brackets()
  let index = cursor.count()
  scan_parameters(cursor)
  while cursor.next_is(0, "async") ||
        cursor.next_is(0, "throws") ||
        cursor.next_is(0, "rethrows") {
    cursor.step()
  }
  let return_type = cursor.read_type_after("->", stop_words=["where"])
  cursor.record_at(index, name, Function, return_type)
}

///|
fn scan_type(cursor : @scanning.Cursor, kind : @declaration.Kind) -> Bool {
  match cursor.at(0) {
    Some(t) if t.is_word() && !member_modifiers.contains(t.text()) => {
      cursor.step()
      cursor.record(t, kind, None)
      cursor.skip_angle_brackets()
      true
    }
    _ => false
  }
}

///|
fn scan_enum_cases(cursor : @scanning.Cursor) -> Unit {
  while true {
    let name = match cursor.at(0) {
      Some(t) if t.is_word() => t
      _ => return
    }
    cursor.step()
    cursor.record(name, EnumCase, None)
    if cursor.next_is(0, "(") {
      cursor.skip_group()
    }
    if cursor.next_is(0, "=") {
      let line = cursor.at(0).unwrap().line()
      while !cursor.is_done() &&
            !cursor.next_is(0, ",") &&
            cursor.at(0).unwrap().line() == line {
        cursor.step()
      }
    }
    if cursor.next_is(0, ",") {
      cursor.step()
    } else {
      return
    }
  }
}

///|
pub fn scan(source : String) -> Array[@declaration.Declaration] {
  let cursor = @scanning.Cursor::new(tokenize(source))
  let enum_bodies : Array[Int32] = []
  let mut depth = 0
  let mut enum_pending = false
  while !cursor.is_done() {
    let token = cursor.at(0).unwrap()
    cursor.step()
    let text = token.text()
    if !token.is_word() {
      if text == "{" {
        depth += 1
        if enum_pending {
          enum_bodies.push(depth)
          enum_pending = false
        }
      } else if text == "}" {
        if enum_bodies.length() > 0 &&
          enum_bodies[enum_bodies.length() - 1] == depth {
          ignore(enum_bodies.pop())
        }
        depth -= 1
      }
      continue
    }
    if cursor.next_is(-2, ".") {
      continue
    }
    match text {
      "let" | "var" => scan_binding(cursor)
      "func" => scan_function(cursor)
      "init" => {
        if cursor.next_is(0, "?") || cursor.next_is(0, "!") {
          cursor.step()
        }
        cursor.skip_angle_brackets()
        scan_parameters(cursor)
      }
      "class" => ignore(scan_type(cursor, Class))
      "struct" => ignore(scan_type(cursor, Struct))
      "protocol" => ignore(scan_type(cursor, Protocol))
      "enum" => if scan_type(cursor, Enum) { enum_pending = true }
      "actor" =>
        if cursor.next_is_word(0) &&
          (
            cursor.next_is(1, "{") ||
            cursor.next_is(1, ":") ||
            cursor.next_is(1, "<")
          ) {
          ignore(scan_type(cursor, Class))
        }
      "typealias" => ignore(scan_type(cursor, TypeAlias))
      "case" =>
        if enum_bodies.length() > 0 &&
          enum_bodies[enum_bodies.length() - 1] == depth {
          scan_enum_cases(cursor)
        }
      _ => ()
    }
  }
  cursor.declarations()
}

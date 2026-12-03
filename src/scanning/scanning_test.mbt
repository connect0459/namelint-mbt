///|
test "Boolean spellings of every language normalize to Boolean" {
  assert_eq(@scanning.normalize_type("Boolean"), "Boolean")
  assert_eq(@scanning.normalize_type("Bool"), "Boolean")
  assert_eq(@scanning.normalize_type("bool"), "Boolean")
  assert_eq(@scanning.normalize_type("Bool?"), "Boolean?")
  assert_eq(@scanning.normalize_type("Bool!"), "Boolean?")
  assert_eq(@scanning.normalize_type("?bool"), "Boolean?")
  assert_eq(@scanning.normalize_type("bool|null"), "Boolean?")
  assert_eq(@scanning.normalize_type("null|bool"), "Boolean?")
}

///|
test "types that are not plain Booleans are kept as written" {
  assert_eq(@scanning.normalize_type("String"), "String")
  assert_eq(@scanning.normalize_type("bool|int"), "bool|int")
  assert_eq(@scanning.normalize_type("[Bool]"), "[Bool]")
}

///|
test "string literals with nested interpolated strings are skipped whole" {
  let lexer = @scanning.Lexer::new("\"a ${f(\"x\")} b\" word")
  lexer.skip_quoted(
    '"',
    interpolation="${",
    nest_open='{',
    nest_close='}',
    multiline=false,
  )
  assert_eq(lexer.slice(lexer.position(), lexer.position() + 5), " word")
}

///|
test "a single-line string stops at the end of the line when unterminated" {
  let lexer = @scanning.Lexer::new("\"open\nnext")
  lexer.skip_quoted(
    '"',
    interpolation="",
    nest_open='(',
    nest_close=')',
    multiline=false,
  )
  assert_eq(lexer.current(), '\n')
}

///|
test "multi-line strings continue across lines" {
  let lexer = @scanning.Lexer::new("'a\nb' tail")
  lexer.skip_quoted(
    '\'',
    interpolation="",
    nest_open='(',
    nest_close=')',
    multiline=true,
  )
  assert_eq(lexer.current(), ' ')
}

///|
test "tokens remember the line and column where they start" {
  let lexer = @scanning.Lexer::new("a\n  bc")
  lexer.step()
  lexer.step()
  lexer.advance(2)
  let start = lexer.position()
  lexer.step()
  lexer.step()
  lexer.emit_span(true, start)
  let token = lexer.tokens()[0]
  assert_eq((token.text(), token.line(), token.column()), ("bc", 2, 3))
}

///|
test "advancing past the end of the source stops at the end" {
  let lexer = @scanning.Lexer::new("ab")
  lexer.advance(5)
  assert_eq(lexer.is_done(), true)
  assert_eq(lexer.position(), 2)
}

///|
test "braces nested inside an interpolation do not end the string early" {
  let lexer = @scanning.Lexer::new("\"${m { 1 }}\" tail")
  lexer.skip_quoted(
    '"',
    interpolation="${",
    nest_open='{',
    nest_close='}',
    multiline=false,
  )
  assert_eq(lexer.current(), ' ')
}

///|
test "a cursor past the last token sees no word" {
  let cursor = @scanning.Cursor::new([])
  assert_eq(cursor.next_is_word(0), false)
  assert_eq(cursor.is_done(), true)
}

///|
test "preceding tokens are returned in source order up to a boundary" {
  let lexer = @scanning.Lexer::new("; a b c")
  while !lexer.is_done() {
    let start = lexer.position()
    if lexer.current() == ' ' {
      lexer.step()
    } else {
      lexer.step()
      lexer.emit_span(lexer.current() != ';', start)
    }
  }
  let cursor = @scanning.Cursor::new(lexer.tokens())
  cursor.advance(4)
  let texts = cursor.preceding(skip=2, stop_at=[";"]).map(fn(t) { t.text() })
  assert_eq(texts, ["a", "b"])
  let all = cursor.preceding(skip=2, stop_at=[]).map(fn(t) { t.text() })
  assert_eq(all, [";", "a", "b"])
}

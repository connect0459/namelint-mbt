///|
fn tokenize(source : String) -> Array[@scanning.Token] {
  let lexer = @scanning.Lexer::new(source)
  while !lexer.is_done() {
    let c = lexer.current()
    let start = lexer.position()
    if c == '\n' || c == ' ' || c == '\t' || c == '\r' {
      lexer.step()
    } else if lexer.starts_with("//") {
      lexer.skip_line_comment()
    } else if lexer.starts_with("/*") {
      lexer.skip_block_comment(nested=true)
    } else if lexer.starts_with("\"\"\"") {
      lexer.skip_delimited("\"\"\"")
    } else if c == '"' {
      lexer.skip_quoted(
        '"',
        interpolation="${",
        nest_open='{',
        nest_close='}',
        multiline=false,
      )
    } else if c == '\'' {
      lexer.step()
      while !lexer.is_done() &&
            lexer.current() != '\'' &&
            lexer.current() != '\n' {
        lexer.advance(if lexer.current() == '\\' { 2 } else { 1 })
      }
      lexer.step()
    } else if c == '`' {
      lexer.step()
      while !lexer.is_done() &&
            lexer.current() != '`' &&
            lexer.current() != '\n' {
        lexer.step()
      }
      lexer.emit(lexer.slice(start + 1, lexer.position()), true, start + 1)
      lexer.step()
    } else if @scanning.is_digit(c) {
      while !lexer.is_done() && @scanning.is_word_part(lexer.current()) {
        lexer.step()
      }
      lexer.emit_span(false, start)
    } else if @scanning.is_word_start(c) {
      while !lexer.is_done() && @scanning.is_word_part(lexer.current()) {
        lexer.step()
      }
      lexer.emit_span(true, start)
    } else if lexer.starts_with("::") || lexer.starts_with("->") {
      lexer.advance(2)
      lexer.emit_span(false, start)
    } else {
      lexer.step()
      lexer.emit_span(false, start)
    }
  }
  lexer.tokens()
}

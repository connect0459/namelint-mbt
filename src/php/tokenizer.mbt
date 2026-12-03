///|
fn skip_heredoc(lexer : @scanning.Lexer) -> Unit {
  lexer.advance(3)
  while lexer.current() == ' ' || lexer.current() == '\t' {
    lexer.step()
  }
  let quoted = lexer.current() == '\'' || lexer.current() == '"'
  if quoted {
    lexer.step()
  }
  let label_start = lexer.position()
  while !lexer.is_done() && @scanning.is_word_part(lexer.current()) {
    lexer.step()
  }
  let label = lexer.slice(label_start, lexer.position())
  while !lexer.is_done() && lexer.current() != '\n' {
    lexer.step()
  }
  while !lexer.is_done() {
    lexer.step()
    let mut indent = 0
    while lexer.peek(indent) == ' ' || lexer.peek(indent) == '\t' {
      indent += 1
    }
    lexer.advance(indent)
    if lexer.starts_with(label) &&
      !@scanning.is_word_part(lexer.peek(label.length())) {
      lexer.advance(label.length())
      return
    }
    while !lexer.is_done() && lexer.current() != '\n' {
      lexer.step()
    }
  }
}

///|
fn tokenize(source : String) -> Array[@scanning.Token] {
  let lexer = @scanning.Lexer::new(source)
  let mut in_php = false
  while !lexer.is_done() {
    if !in_php {
      if lexer.starts_with("<?php") {
        lexer.advance(5)
        in_php = true
      } else if lexer.starts_with("<?=") {
        lexer.advance(3)
        in_php = true
      } else {
        lexer.step()
      }
      continue
    }
    let c = lexer.current()
    let start = lexer.position()
    if c == '\n' || c == ' ' || c == '\t' || c == '\r' {
      lexer.step()
    } else if lexer.starts_with("?>") {
      lexer.advance(2)
      in_php = false
    } else if lexer.starts_with("//") || (c == '#' && lexer.peek(1) != '[') {
      lexer.skip_line_comment()
    } else if lexer.starts_with("/*") {
      lexer.skip_block_comment(nested=false)
    } else if c == '\'' {
      lexer.skip_quoted(
        '\'',
        interpolation="",
        nest_open='(',
        nest_close=')',
        multiline=true,
      )
    } else if c == '"' {
      lexer.skip_quoted(
        '"',
        interpolation="{$",
        nest_open='{',
        nest_close='}',
        multiline=true,
      )
    } else if lexer.starts_with("<<<") {
      skip_heredoc(lexer)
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
    } else if lexer.starts_with("...") {
      lexer.advance(3)
      lexer.emit_span(false, start)
    } else if lexer.starts_with("::") ||
      lexer.starts_with("->") ||
      lexer.starts_with("=>") {
      lexer.advance(2)
      lexer.emit_span(false, start)
    } else {
      lexer.step()
      lexer.emit_span(false, start)
    }
  }
  lexer.tokens()
}

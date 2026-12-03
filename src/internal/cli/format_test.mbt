///|
fn sample() -> Array[@rule.Diagnostic] {
  @lint.lint_sources([
    @lint.Source::new("a.kt", Kotlin, "val x = 1\nval msg = 2"),
  ])
}

///|
test "text output lists one line per diagnostic and a summary" {
  assert_eq(
    @cli.format_text(sample(), []),
    (
      #|a.kt:1:5: warn [single-letter-name] Single-letter name `x` does not say what it represents
      #|a.kt:2:5: warn [abbreviation] Abbreviation `msg` should be spelled out as `message`
      #|Found 2 diagnostics (0 errors, 2 warnings)
    ),
  )
}

///|
test "text output says so when nothing is reported" {
  assert_eq(@cli.format_text([], []), "No diagnostics")
}

///|
test "text output lists unreadable paths" {
  assert_eq(
    @cli.format_text([], ["missing.kt: not found"]),
    (
      #|namelint: missing.kt: not found
      #|No diagnostics
    ),
  )
}

///|
fn number_of(json : Json) -> Double {
  match json {
    Number(n, ..) => n
    _ => abort("expected a number")
  }
}

///|
fn string_of(json : Json) -> String {
  match json {
    String(text) => text
    _ => abort("expected a string")
  }
}

///|
fn array_of(json : Json) -> Array[Json] {
  match json {
    Array(items) => items
    _ => abort("expected an array")
  }
}

///|
fn object_of(json : Json) -> Map[String, Json] {
  match json {
    Object(entries) => entries
    _ => abort("expected an object")
  }
}

///|
test "JSON output carries every field, a summary and unreadable paths" {
  let root = object_of(
    @json.parse(@cli.format_json(sample(), ["missing.kt: not found"])),
  )
  let first = object_of(array_of(root["diagnostics"])[0])
  assert_eq(string_of(first["file"]), "a.kt")
  assert_eq(number_of(first["line"]), 1.0)
  assert_eq(number_of(first["column"]), 5.0)
  assert_eq(string_of(first["severity"]), "warn")
  assert_eq(string_of(first["rule"]), "single-letter-name")
  assert_eq(string_of(first["name"]), "x")
  assert_eq(string_of(first["message"]).has_prefix("Single-letter"), true)
  let summary = object_of(root["summary"])
  assert_eq(number_of(summary["total"]), 2.0)
  assert_eq(number_of(summary["errors"]), 0.0)
  assert_eq(number_of(summary["warnings"]), 2.0)
  assert_eq(array_of(root["errors"]).length(), 1)
}

///|
test "error severity is counted and named" {
  let rule = @rule.SingleLetterName::new()
  let diagnostics = @lint.lint_kotlin("val x = 1", rules=[
    @rule.Configured::new(rule, Error),
  ])
  assert_eq(
    @cli.format_text(diagnostics, []).has_suffix("(1 errors, 0 warnings)"),
    true,
  )
  assert_eq(@cli.format_text(diagnostics, []).contains(": error ["), true)
}

///|
test "severity names are lowercase words" {
  assert_eq(@cli.severity_name(Error), "error")
  assert_eq(@cli.severity_name(Warn), "warn")
  assert_eq(@cli.severity_name(Off), "off")
}

///|
test "ignore files are listed only when they are supplied" {
  let listed = @cli.format_text(sample(), [], ignore_files=[
    "/home/u/.config/git/ignore",
  ])
  assert_eq(
    listed.contains("namelint: ignore file: /home/u/.config/git/ignore\n"),
    true,
  )
  assert_eq(@cli.format_text(sample(), []).contains("ignore file"), false)
  assert_eq(
    @cli.format_text([], [], ignore_files=["a"]),
    "namelint: ignore file: a\nNo diagnostics",
  )
  let root = object_of(
    @json.parse(@cli.format_json(sample(), [], ignore_files=["a", "b"])),
  )
  assert_eq(array_of(root["ignore_files"]).map(fn(item) { string_of(item) }), [
    "a", "b",
  ])
  let plain = object_of(@json.parse(@cli.format_json(sample(), [])))
  assert_eq(plain.contains("ignore_files"), false)
}

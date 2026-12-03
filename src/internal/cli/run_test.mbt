///|
fn run_captured(args : Array[String]) -> (Int32, String) {
  let lines : Array[String] = []
  let code = @cli.run_to(["namelint", ..args], fn(line) { lines.push(line) })
  (code, lines.join("\n"))
}

///|
test "help prints usage and succeeds" {
  let (code, output) = run_captured(["--help"])
  assert_eq(code, 0)
  assert_eq(output.has_prefix("Usage: namelint"), true)
}

///|
test "a usage error is reported with the usage hint and exit code 2" {
  let (code, output) = run_captured([])
  assert_eq(code, 2)
  assert_eq(output.has_prefix("namelint: No paths given"), true)
  assert_eq(output.contains("Usage: namelint"), true)
}

///|
test "linting a directory reports diagnostics in file order and exits 0 for warnings" {
  let root = fixture()
  let (code, output) = run_captured([root])
  assert_eq(code, 0)
  let lines = output.split("\n").map(fn(line) { line.to_owned() }).collect()
  assert_eq(lines.length(), 3)
  assert_eq(
    lines[0].has_prefix("\{root}/src/Main.kt:1:5: warn [single-letter-name]"),
    true,
  )
  assert_eq(
    lines[1].has_prefix("\{root}/src/View.swift:1:5: warn [single-letter-name]"),
    true,
  )
  assert_eq(lines[2], "Found 2 diagnostics (0 errors, 2 warnings)")
  remove_all(root)
}

///|
test "JSON output is a single document" {
  let root = fixture()
  let (code, output) = run_captured(["--format=json", root])
  assert_eq(code, 0)
  let json = @json.parse(output)
  assert_eq(number_of(object_of(object_of(json)["summary"])["total"]), 2.0)
  remove_all(root)
}

///|
test "a vocabulary file tunes the rules" {
  let root = fixture()
  write(root + "/vocab.json", "{\"allowed_abbreviations\": [\"x\"]}")
  write(root + "/src/Names.kt", "fun removeUser() {}\n")
  write(
    root + "/synonyms.json",
    "{\"synonyms\": [{\"canonical\": \"delete\", \"aliases\": [\"remove\"]}]}",
  )
  let (code, output) = run_captured([
    "--vocabulary",
    root + "/synonyms.json",
    root + "/src/Names.kt",
  ])
  assert_eq(code, 0)
  assert_eq(output.contains("[synonym]"), true)
  remove_all(root)
}

///|
test "an unreadable or invalid vocabulary is a usage error" {
  let root = fixture()
  let (missing_code, missing) = run_captured(["--vocabulary=nope.json", root])
  assert_eq(missing_code, 2)
  assert_eq(missing.has_prefix("namelint: nope.json: "), true)
  write(root + "/bad.json", "{\"unknown\": 1}")
  let (bad_code, bad) = run_captured(["--vocabulary", root + "/bad.json", root])
  assert_eq(bad_code, 2)
  assert_eq(bad.contains("Unknown key `unknown`"), true)
  remove_all(root)
}

///|
test "unreadable paths are reported and make the run fail" {
  let (code, output) = run_captured(["no_such_path_here"])
  assert_eq(code, 2)
  assert_eq(output.contains("namelint: no_such_path_here: "), true)
}

///|
test "exit codes distinguish errors, read failures and clean runs" {
  let rule = @rule.SingleLetterName::new()
  let errors = @lint.lint_kotlin("val x = 1", rules=[
    @rule.Configured::new(rule, Error),
  ])
  let warnings = @lint.lint_kotlin("val x = 1")
  assert_eq(@cli.exit_code(errors, []), 1)
  assert_eq(@cli.exit_code(warnings, []), 0)
  assert_eq(@cli.exit_code(warnings, ["unreadable"]), 2)
  assert_eq(@cli.exit_code(errors, ["unreadable"]), 1)
}

///|
test "rule severities from a configuration file change output and exit code" {
  let root = fixture()
  write(
    root + "/namelint.json",
    "{\"rules\": {\"single-letter-name\": \"error\"}, \"languages\": {\"swift\": {\"rules\": {\"single-letter-name\": \"off\"}}}}",
  )
  let (code, output) = run_captured([
    "--config",
    root + "/namelint.json",
    root + "/src",
  ])
  assert_eq(code, 1)
  assert_eq(output.contains("Main.kt:1:5: error [single-letter-name]"), true)
  assert_eq(output.contains("View.swift"), false)
  assert_eq(output.has_suffix("(1 errors, 0 warnings)"), true)
  remove_all(root)
}

///|
test "the configured format is the default and a flag overrides it" {
  let root = fixture()
  write(root + "/namelint.json", "{\"format\": \"json\"}")
  let (_, configured) = run_captured([
    "--config",
    root + "/namelint.json",
    root + "/src",
  ])
  assert_eq(configured.has_prefix("{"), true)
  let (_, overridden) = run_captured([
    "--config",
    root + "/namelint.json",
    "--format=text",
    root + "/src",
  ])
  assert_eq(overridden.contains("Found 2 diagnostics"), true)
  remove_all(root)
}

///|
test "configured excludes are merged with the command line" {
  let root = fixture()
  write(root + "/namelint.json", "{\"exclude\": [\"src\"]}")
  let (code, output) = run_captured(["--config", root + "/namelint.json", root])
  assert_eq(code, 0)
  assert_eq(output, "No diagnostics")
  write(root + "/namelint.json", "{\"exclude\": [\"nothing\"]}")
  let (_, merged) = run_captured([
    "--config",
    root + "/namelint.json",
    "--exclude",
    "src",
    root,
  ])
  assert_eq(merged, "No diagnostics")
  remove_all(root)
}

///|
test "a vocabulary path in the configuration is relative to the configuration file" {
  let root = fixture()
  write(root + "/src/Names.kt", "fun removeUser() {}\n")
  write(
    root + "/vocab.json",
    "{\"synonyms\": [{\"canonical\": \"delete\", \"aliases\": [\"remove\"]}]}",
  )
  write(root + "/namelint.json", "{\"vocabulary\": \"vocab.json\"}")
  let (_, output) = run_captured([
    "--config",
    root + "/namelint.json",
    root + "/src/Names.kt",
  ])
  assert_eq(output.contains("[synonym]"), true)
  remove_all(root)
}

///|
test "an inline vocabulary works and a command line vocabulary replaces it" {
  let root = fixture()
  write(root + "/src/Names.kt", "fun removeUser() {}\n")
  write(
    root + "/namelint.json",
    "{\"vocabulary\": {\"synonyms\": [{\"canonical\": \"delete\", \"aliases\": [\"remove\"]}]}}",
  )
  let (_, inline) = run_captured([
    "--config",
    root + "/namelint.json",
    root + "/src/Names.kt",
  ])
  assert_eq(inline.contains("[synonym]"), true)
  write(root + "/empty.json", "{}")
  let (_, replaced) = run_captured([
    "--config",
    root + "/namelint.json",
    "--vocabulary",
    root + "/empty.json",
    root + "/src/Names.kt",
  ])
  assert_eq(replaced, "No diagnostics")
  remove_all(root)
}

///|
test "an unreadable or invalid configuration is a usage error" {
  let (missing_code, missing) = run_captured(["--config=nope.json", "src"])
  assert_eq(missing_code, 2)
  assert_eq(missing.has_prefix("namelint: nope.json: "), true)
  let root = fixture()
  write(root + "/bad.json", "{\"rules\": {\"nonsense\": \"off\"}}")
  let (bad_code, bad) = run_captured(["--config", root + "/bad.json", root])
  assert_eq(bad_code, 2)
  assert_eq(bad.contains("Unknown rule `nonsense`"), true)
  remove_all(root)
}

///|
test "namelint.json in the working directory is used when no config is given" {
  let root = fixture()
  write("namelint.json", "{\"rules\": {\"single-letter-name\": \"off\"}}")
  let (code, output) = run_captured([root + "/src"])
  @fs.remove_file("namelint.json") catch {
    _ => ()
  }
  assert_eq(code, 0)
  assert_eq(output, "No diagnostics")
  remove_all(root)
}

///|
test "a vocabulary path without a directory is used as written" {
  let root = fixture()
  write("namelint_vocab_fixture.json", "{}")
  write("namelint.json", "{\"vocabulary\": \"namelint_vocab_fixture.json\"}")
  let (code, _) = run_captured([root + "/src"])
  @fs.remove_file("namelint.json") catch {
    _ => ()
  }
  @fs.remove_file("namelint_vocab_fixture.json") catch {
    _ => ()
  }
  assert_eq(code, 0)
  remove_all(root)
}

///|
test "vocabulary paths are resolved against the configuration file's directory" {
  assert_eq(
    @cli.resolve_relative("/etc/namelint.json", "/srv/vocab.json"),
    "/srv/vocab.json",
  )
  assert_eq(
    @cli.resolve_relative("conf/namelint.json", "vocab.json"),
    "conf/vocab.json",
  )
  assert_eq(@cli.resolve_relative("namelint.json", "vocab.json"), "vocab.json")
}

///|
test "gitignore applies to a run unless it is switched off by flag or configuration" {
  let root = git_fixture()
  let (_, ignored) = run_captured(["--format=json", root + "/src"])
  assert_eq(
    array_of(object_of(@json.parse(ignored))["diagnostics"]).length(),
    3,
  )
  let (_, flag) = run_captured([
    "--no-gitignore",
    "--format=json",
    root + "/src",
  ])
  assert_eq(array_of(object_of(@json.parse(flag))["diagnostics"]).length(), 6)
  write(root + "/namelint.json", "{\"gitignore\": false}")
  let (_, configured) = run_captured([
    "--config",
    root + "/namelint.json",
    "--format=json",
    root + "/src",
  ])
  assert_eq(
    array_of(object_of(@json.parse(configured))["diagnostics"]).length(),
    6,
  )
  remove_all(root)
}

///|
test "configured test patterns relax parameter rules in a run" {
  let root = fixture()
  @fs.create_dir(root + "/src/spec") catch {
    _ => abort("cannot create fixture")
  }
  write(root + "/src/spec/Check.kt", "fun check(expected: Boolean) {}\n")
  let (_, without) = run_captured([root + "/src/spec/Check.kt"])
  assert_eq(without.contains("[boolean-prefix]"), true)
  write(root + "/namelint.json", "{\"tests\": [\"**/spec/**\"]}")
  let (_, with_tests) = run_captured([
    "--config",
    root + "/namelint.json",
    root + "/src/spec/Check.kt",
  ])
  assert_eq(with_tests, "No diagnostics")
  remove_all(root)
}

///|
test "the global ignore file is applied by default, logged with --verbose and switchable off" {
  let root = git_fixture()
  let global = global_fixture("Main.kt\n")
  let (_, quiet) = run_captured([root + "/src"])
  assert_eq(quiet.contains("ignore file"), false)
  assert_eq(quiet.contains("Main.kt"), false)
  let (_, verbose) = run_captured(["--verbose", root + "/src"])
  assert_eq(
    verbose.contains(
      "namelint: ignore file: " + @cli.absolute_path(global) + "/git/ignore",
    ),
    true,
  )
  assert_eq(
    verbose.contains(
      "namelint: ignore file: " + @cli.absolute_path(root) + "/src/.gitignore",
    ),
    true,
  )
  let (_, off) = run_captured([
    "--no-global-gitignore",
    "--verbose",
    root + "/src",
  ])
  assert_eq(off.contains("/git/ignore"), false)
  assert_eq(off.contains("Main.kt"), true)
  write(root + "/namelint.json", "{\"globalGitignore\": false}")
  let (_, configured) = run_captured([
    "--config",
    root + "/namelint.json",
    root + "/src",
  ])
  assert_eq(configured.contains("Main.kt"), true)
  let (_, none) = run_captured(["--no-gitignore", "--verbose", root + "/src"])
  assert_eq(none.contains("ignore file"), false)
  let (_, json) = run_captured(["--verbose", "--format=json", root + "/src"])
  assert_eq(
    array_of(object_of(@json.parse(json))["ignore_files"]).length() > 0,
    true,
  )
  remove_all(root)
  remove_all(global)
}

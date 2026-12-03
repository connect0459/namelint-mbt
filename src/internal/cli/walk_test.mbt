///|
test "the language is chosen from the file extension" {
  assert_eq(@cli.language_of("a/Main.kt"), Some(Kotlin))
  assert_eq(@cli.language_of("View.swift"), Some(Swift))
  assert_eq(@cli.language_of("index.php"), Some(Php))
  assert_eq(@cli.language_of("README.md"), None)
  assert_eq(@cli.language_of("Makefile"), None)
}

///|
test "hidden directories and common dependency or build directories are excluded" {
  assert_eq(@cli.is_excluded(".git", []), true)
  assert_eq(@cli.is_excluded("vendor", []), true)
  assert_eq(@cli.is_excluded("build", []), true)
  assert_eq(@cli.is_excluded("Pods", []), true)
  assert_eq(@cli.is_excluded("node_modules", []), true)
  assert_eq(@cli.is_excluded(".build", []), true)
  assert_eq(@cli.is_excluded("DerivedData", []), true)
  assert_eq(@cli.is_excluded("src", []), false)
  assert_eq(@cli.is_excluded("generated", ["generated"]), true)
}

///|
fn fixture() -> String {
  let root = "namelint_cli_fixture"
  if @fs.path_exists(root) {
    remove_all(root)
  }
  @fs.create_dir(root) catch {
    _ => abort("cannot create fixture")
  }
  @fs.create_dir(root + "/src") catch {
    _ => abort("cannot create fixture")
  }
  @fs.create_dir(root + "/vendor") catch {
    _ => abort("cannot create fixture")
  }
  @fs.create_dir(root + "/.hidden") catch {
    _ => abort("cannot create fixture")
  }
  write(root + "/src/Main.kt", "val x = 1\n")
  write(root + "/src/Notes.md", "val ignored = 1\n")
  write(root + "/src/View.swift", "let y = 2\n")
  write(root + "/vendor/Lib.kt", "val z = 3\n")
  write(root + "/.hidden/Secret.kt", "val w = 4\n")
  root
}

///|
fn write(path : String, text : String) -> Unit {
  @fs.write_string_to_file(path, text) catch {
    _ => abort("cannot write fixture")
  }
}

///|
fn remove_all(root : String) -> Unit {
  let names = @fs.read_dir(root) catch { _ => return }
  for name in names {
    let path = root + "/" + name
    let is_directory = @fs.is_dir(path) catch { _ => false }
    if is_directory {
      remove_all(path)
    } else {
      @fs.remove_file(path) catch {
        _ => ()
      }
    }
  }
  @fs.remove_dir(root) catch {
    _ => ()
  }
}

///|
test "directories are walked in name order, skipping excluded names and other files" {
  let root = fixture()
  let collected = @cli.collect_sources([root], [])
  assert_eq(collected.sources.map(fn(s) { s.0 }), [
    root + "/src/Main.kt",
    root + "/src/View.swift",
  ])
  assert_eq(collected.errors, [])
  remove_all(root)
}

///|
test "a file named explicitly is read even inside an excluded directory" {
  let root = fixture()
  let collected = @cli.collect_sources([root + "/vendor/Lib.kt"], [])
  assert_eq(collected.sources.map(fn(s) { s.0 }), [root + "/vendor/Lib.kt"])
  assert_eq(collected.sources[0].1, "val z = 3\n")
  remove_all(root)
}

///|
test "user excludes apply to directories during the walk" {
  let root = fixture()
  let collected = @cli.collect_sources([root], ["src"])
  assert_eq(collected.sources, [])
  remove_all(root)
}

///|
test "paths that cannot be read are reported without stopping the run" {
  let root = fixture()
  let collected = @cli.collect_sources(
    ["no_such_path_here", root + "/src/Main.kt"],
    [],
  )
  assert_eq(collected.sources.map(fn(s) { s.0 }), [root + "/src/Main.kt"])
  assert_eq(collected.errors.length(), 1)
  assert_eq(collected.errors[0].has_prefix("no_such_path_here: "), true)
  remove_all(root)
}

///|
test "a trailing slash on a directory does not double the separator" {
  let root = fixture()
  let collected = @cli.collect_sources([root + "/src/"], [])
  assert_eq(collected.sources.map(fn(s) { s.0 }), [
    root + "/src/Main.kt",
    root + "/src/View.swift",
  ])
  remove_all(root)
}

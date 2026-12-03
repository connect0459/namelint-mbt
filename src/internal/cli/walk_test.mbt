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

///|
fn git_fixture() -> String {
  let root = "namelint_cli_git_fixture"
  if @fs.path_exists(root) {
    remove_all(root)
  }
  for
    directory in [
      root,
      root + "/.git",
      root + "/src",
      root + "/src/nested",
      root + "/generated",
    ] {
    @fs.create_dir(directory) catch {
      _ => abort("cannot create fixture")
    }
  }
  write(root + "/.gitignore", "generated/\n*.tmp.kt\n/only_root.kt\n")
  write(root + "/src/.gitignore", "Local.kt\n!Ignored.tmp.kt\n")
  write(root + "/src/nested/.gitignore", "*\n")
  write(root + "/src/Main.kt", "val x = 1\n")
  write(root + "/src/Ignored.tmp.kt", "val a = 1\n")
  write(root + "/src/Other.tmp.kt", "val b = 1\n")
  write(root + "/src/Local.kt", "val c = 1\n")
  write(root + "/src/only_root.kt", "val d = 1\n")
  write(root + "/src/nested/Deep.kt", "val e = 1\n")
  write(root + "/generated/Gen.kt", "val f = 1\n")
  write(root + "/only_root.kt", "val g = 1\n")
  root
}

///|
fn names_of(collected : @cli.Collected, root : String) -> Array[String] {
  collected.sources.map(fn(source) { source.0[root.length() + 1:].to_owned() })
}

///|
test "gitignore files decide what a directory walk visits" {
  let root = git_fixture()
  let collected = @cli.collect_sources([root], [])
  assert_eq(names_of(collected, root), [
    "src/Ignored.tmp.kt", "src/Main.kt", "src/only_root.kt",
  ])
  remove_all(root)
}

///|
test "gitignore files above the scanned directory apply up to the repository root" {
  let root = git_fixture()
  let collected = @cli.collect_sources([root + "/src"], [])
  assert_eq(names_of(collected, root), [
    "src/Ignored.tmp.kt", "src/Main.kt", "src/only_root.kt",
  ])
  remove_all(root)
}

///|
test "gitignore can be switched off" {
  let root = git_fixture()
  let collected = @cli.collect_sources([root], [], gitignore=false)
  assert_eq(names_of(collected, root), [
    "generated/Gen.kt", "only_root.kt", "src/Ignored.tmp.kt", "src/Local.kt", "src/Main.kt",
    "src/Other.tmp.kt", "src/nested/Deep.kt", "src/only_root.kt",
  ])
  remove_all(root)
}

///|
test "a file named explicitly is read even when gitignore excludes it" {
  let root = git_fixture()
  let collected = @cli.collect_sources([root + "/generated/Gen.kt"], [])
  assert_eq(names_of(collected, root), ["generated/Gen.kt"])
  remove_all(root)
}

///|
test "without a repository only the gitignore files at and below the scanned path apply" {
  let root = "/tmp/namelint_gitignore_no_repo_fixture"
  if @fs.path_exists(root) {
    remove_all(root)
  }
  for directory in [root, root + "/src"] {
    @fs.create_dir(directory) catch {
      _ => abort("cannot create fixture")
    }
  }
  write(root + "/.gitignore", "*.tmp.kt\n")
  write(root + "/src/.gitignore", "Local.kt\n")
  write(root + "/src/Main.kt", "val x = 1\n")
  write(root + "/src/Other.tmp.kt", "val y = 1\n")
  write(root + "/src/Local.kt", "val z = 1\n")
  let collected = @cli.collect_sources([root + "/src"], [])
  assert_eq(collected.sources.map(fn(s) { s.0 }), [
    root + "/src/Main.kt",
    root + "/src/Other.tmp.kt",
  ])
  remove_all(root)
}

///|
test "names within a directory are visited alphabetically, not by length" {
  let root = fixture()
  write(root + "/src/A.kt", "val a1 = 1\n")
  write(root + "/src/Longer.kt", "val a2 = 1\n")
  let collected = @cli.collect_sources([root + "/src"], [])
  assert_eq(collected.sources.map(fn(s) { s.0 }), [
    root + "/src/A.kt",
    root + "/src/Longer.kt",
    root + "/src/Main.kt",
    root + "/src/View.swift",
  ])
  remove_all(root)
}

///|
test "paths with dot segments are normalized before gitignore files are located" {
  let root = git_fixture()
  let collected = @cli.collect_sources([root + "/src/./nested/../../src"], [])
  assert_eq(names_of(collected, root), [
    "src/./nested/../../src/Ignored.tmp.kt", "src/./nested/../../src/Main.kt", "src/./nested/../../src/only_root.kt",
  ])
  remove_all(root)
}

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
fn hermetic_environment() -> Unit {
  @env.set_env_var("XDG_CONFIG_HOME", "/nonexistent/namelint-xdg")
}

///|
fn fixture() -> String {
  hermetic_environment()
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
fn temporary_root(name : String) -> String {
  let base = match @env.get_env_var("TMPDIR") {
    Some(value) => value
    None =>
      match @env.get_env_var("TEMP") {
        Some(value) => value
        None => "/tmp"
      }
  }
  base + "/" + name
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
  hermetic_environment()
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
  let root = temporary_root("namelint_gitignore_no_repo_fixture")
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

///|
fn global_fixture(content : String) -> String {
  let directory = "namelint_cli_xdg_fixture"
  if @fs.path_exists(directory) {
    remove_all(directory)
  }
  @fs.create_dir(directory) catch {
    _ => abort("cannot create fixture")
  }
  @fs.create_dir(directory + "/git") catch {
    _ => abort("cannot create fixture")
  }
  write(directory + "/git/ignore", content)
  @env.set_env_var("XDG_CONFIG_HOME", @cli.absolute_path(directory))
  directory
}

///|
test "the global ignore file applies inside a repository and has the lowest precedence" {
  let root = git_fixture()
  let global = global_fixture("Main.kt\nOther.tmp.kt\n")
  write(root + "/src/.gitignore", "Local.kt\n!Ignored.tmp.kt\n!Main.kt\n")
  let collected = @cli.collect_sources([root], [])
  assert_eq(names_of(collected, root), [
    "src/Ignored.tmp.kt", "src/Main.kt", "src/only_root.kt",
  ])
  let without = @cli.collect_sources([root], [], global_gitignore=false)
  assert_eq(names_of(without, root), [
    "src/Ignored.tmp.kt", "src/Main.kt", "src/only_root.kt",
  ])
  write(root + "/src/.gitignore", "Local.kt\n")
  let hidden = @cli.collect_sources([root], [])
  assert_eq(names_of(hidden, root), ["src/only_root.kt"])
  let shown = @cli.collect_sources([root], [], global_gitignore=false)
  assert_eq(names_of(shown, root), ["src/Main.kt", "src/only_root.kt"])
  remove_all(root)
  remove_all(global)
}

///|
test "info/exclude of the repository is read like the global file" {
  let root = git_fixture()
  @fs.create_dir(root + "/.git/info") catch {
    _ => abort("cannot create fixture")
  }
  write(root + "/.git/info/exclude", "Main.kt\n")
  let collected = @cli.collect_sources([root + "/src"], [])
  assert_eq(names_of(collected, root), [
    "src/Ignored.tmp.kt", "src/only_root.kt",
  ])
  let off = @cli.collect_sources([root + "/src"], [], global_gitignore=false)
  assert_eq(names_of(off, root), [
    "src/Ignored.tmp.kt", "src/Main.kt", "src/only_root.kt",
  ])
  remove_all(root)
}

///|
test "the home directory is used when XDG_CONFIG_HOME is not set" {
  let root = git_fixture()
  let home = "namelint_cli_home_fixture"
  if @fs.path_exists(home) {
    remove_all(home)
  }
  for directory in [home, home + "/.config", home + "/.config/git"] {
    @fs.create_dir(directory) catch {
      _ => abort("cannot create fixture")
    }
  }
  write(home + "/.config/git/ignore", "Main.kt\n")
  let previous_home = @env.get_env_var("HOME")
  @env.unset_env_var("XDG_CONFIG_HOME")
  @env.set_env_var("HOME", @cli.absolute_path(home))
  let collected = @cli.collect_sources([root], [])
  match previous_home {
    Some(value) => @env.set_env_var("HOME", value)
    None => @env.unset_env_var("HOME")
  }
  assert_eq(names_of(collected, root), [
    "src/Ignored.tmp.kt", "src/only_root.kt",
  ])
  remove_all(root)
  remove_all(home)
}

///|
test "the user profile directory is used when neither XDG_CONFIG_HOME nor HOME is set" {
  let root = git_fixture()
  let profile = "namelint_cli_profile_fixture"
  if @fs.path_exists(profile) {
    remove_all(profile)
  }
  for directory in [profile, profile + "/.config", profile + "/.config/git"] {
    @fs.create_dir(directory) catch {
      _ => abort("cannot create fixture")
    }
  }
  write(profile + "/.config/git/ignore", "Main.kt\n")
  let previous_home = @env.get_env_var("HOME")
  let previous_profile = @env.get_env_var("USERPROFILE")
  @env.unset_env_var("XDG_CONFIG_HOME")
  @env.unset_env_var("HOME")
  @env.set_env_var("USERPROFILE", @cli.absolute_path(profile))
  let collected = @cli.collect_sources([root], [])
  match previous_home {
    Some(value) => @env.set_env_var("HOME", value)
    None => ()
  }
  match previous_profile {
    Some(value) => @env.set_env_var("USERPROFILE", value)
    None => @env.unset_env_var("USERPROFILE")
  }
  assert_eq(names_of(collected, root), [
    "src/Ignored.tmp.kt", "src/only_root.kt",
  ])
  remove_all(root)
  remove_all(profile)
}

///|
test "ignore files that were read are listed in reading order without duplicates" {
  let root = git_fixture()
  let global = global_fixture("*.never\n")
  @fs.create_dir(root + "/.git/info") catch {
    _ => abort("cannot create fixture")
  }
  write(root + "/.git/info/exclude", "*.never\n")
  let collected = @cli.collect_sources([root, root + "/src"], [])
  let base = @cli.absolute_path(root)
  assert_eq(collected.ignore_files, [
    @cli.absolute_path(global) + "/git/ignore",
    base + "/.git/info/exclude",
    base + "/.gitignore",
    base + "/src/.gitignore",
    base + "/src/nested/.gitignore",
  ])
  remove_all(root)
  remove_all(global)
}

///|
test "no global ignore file is read outside a repository or when none exists" {
  let root = git_fixture()
  let global = global_fixture("Main.kt\n")
  let outside = temporary_root("namelint_global_no_repo_fixture")
  if @fs.path_exists(outside) {
    remove_all(outside)
  }
  for directory in [outside, outside + "/src"] {
    @fs.create_dir(directory) catch {
      _ => abort("cannot create fixture")
    }
  }
  write(outside + "/src/Main.kt", "val x = 1\n")
  let collected = @cli.collect_sources([outside + "/src"], [])
  assert_eq(collected.sources.length(), 1)
  assert_eq(collected.ignore_files, [])
  remove_all(outside)
  remove_all(root)
  remove_all(global)
}

///|
test "gitignore files of intermediate ancestors apply even when the repository root has none" {
  hermetic_environment()
  let root = "namelint_cli_ancestor_fixture"
  if @fs.path_exists(root) {
    remove_all(root)
  }
  for
    directory in [
      root,
      root + "/.git",
      root + "/src",
      root + "/src/sub",
      root + "/src/sub/deep",
    ] {
    @fs.create_dir(directory) catch {
      _ => abort("cannot create fixture")
    }
  }
  write(root + "/src/.gitignore", "D.kt\n")
  write(root + "/src/sub/deep/D.kt", "val d = 1\n")
  write(root + "/src/sub/deep/E.kt", "val e = 1\n")
  let collected = @cli.collect_sources([root + "/src/sub/deep"], [])
  assert_eq(collected.sources.map(fn(s) { s.0 }), [root + "/src/sub/deep/E.kt"])
  remove_all(root)
}

///|
test "no global ignore file is read when neither XDG_CONFIG_HOME nor HOME is set" {
  let root = git_fixture()
  let previous_home = @env.get_env_var("HOME")
  @env.unset_env_var("XDG_CONFIG_HOME")
  @env.unset_env_var("HOME")
  let collected = @cli.collect_sources([root], [])
  match previous_home {
    Some(value) => @env.set_env_var("HOME", value)
    None => ()
  }
  hermetic_environment()
  assert_eq(collected.ignore_files.length(), 3)
  remove_all(root)
}

///|
test "windows drive paths are normalized to forward slashes without losing the drive" {
  assert_eq(@cli.absolute_path("C:\\work\\.\\repo\\..\\src"), "C:/work/src")
  assert_eq(@cli.absolute_path("d:/work/src/"), "d:/work/src")
}

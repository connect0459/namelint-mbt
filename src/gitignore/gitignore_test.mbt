///|
fn verdict(
  patterns : String,
  path : String,
  is_dir~ : Bool = false,
) -> @gitignore.Verdict {
  @gitignore.Rules::parse(patterns).verdict(path, is_dir~)
}

///|
test "a name pattern matches at any depth" {
  assert_eq(verdict("*.log", "x.log"), Ignored)
  assert_eq(verdict("*.log", "a/b/x.log"), Ignored)
  assert_eq(verdict("*.log", "x.txt"), NoMatch)
  assert_eq(verdict("node_modules", "a/node_modules", is_dir=true), Ignored)
  assert_eq(verdict("node_modules", "node_modules"), Ignored)
}

///|
test "a trailing slash limits a pattern to directories" {
  assert_eq(verdict("build/", "build", is_dir=true), Ignored)
  assert_eq(verdict("build/", "src/build", is_dir=true), Ignored)
  assert_eq(verdict("build/", "build"), NoMatch)
}

///|
test "a slash inside a pattern anchors it to the ignore file's directory" {
  assert_eq(verdict("/build", "build"), Ignored)
  assert_eq(verdict("/build", "src/build"), NoMatch)
  assert_eq(verdict("doc/frotz", "doc/frotz"), Ignored)
  assert_eq(verdict("doc/frotz", "a/doc/frotz"), NoMatch)
  assert_eq(verdict("a/*.txt", "a/x.txt"), Ignored)
  assert_eq(verdict("a/*.txt", "a/b/x.txt"), NoMatch)
}

///|
test "the last matching pattern decides and a bang re-includes" {
  assert_eq(verdict("*.log\n!keep.log", "keep.log"), Allowed)
  assert_eq(verdict("*.log\n!keep.log", "other.log"), Ignored)
  assert_eq(verdict("!keep.log\n*.log", "keep.log"), Ignored)
}

///|
test "double asterisks match any number of directories" {
  assert_eq(verdict("**/foo", "foo"), Ignored)
  assert_eq(verdict("**/foo", "a/b/foo"), Ignored)
  assert_eq(verdict("a/**/b", "a/b"), Ignored)
  assert_eq(verdict("a/**/b", "a/x/y/b"), Ignored)
  assert_eq(verdict("a/**/b", "x/a/b"), NoMatch)
  assert_eq(verdict("abc/**", "abc/x"), Ignored)
  assert_eq(verdict("abc/**", "abc/x/y"), Ignored)
  assert_eq(verdict("abc/**", "abc"), NoMatch)
  assert_eq(verdict("**", "anything/at/all"), Ignored)
}

///|
test "question marks and character classes match single characters" {
  assert_eq(verdict("file?.txt", "file1.txt"), Ignored)
  assert_eq(verdict("file?.txt", "file.txt"), NoMatch)
  assert_eq(verdict("[a-c]x", "bx"), Ignored)
  assert_eq(verdict("[a-c]x", "dx"), NoMatch)
  assert_eq(verdict("[!a]x", "bx"), Ignored)
  assert_eq(verdict("[!a]x", "ax"), NoMatch)
  assert_eq(verdict("[^a]x", "ax"), NoMatch)
  assert_eq(verdict("[]]x", "]x"), Ignored)
  assert_eq(verdict("[a\\]]x", "]x"), Ignored)
  assert_eq(verdict("[ab", "[ab"), Ignored)
}

///|
test "asterisks never cross a slash and may match nothing" {
  assert_eq(verdict("a*b", "ab"), Ignored)
  assert_eq(verdict("a*b", "axxb"), Ignored)
  assert_eq(verdict("a*b*c", "a1b2c"), Ignored)
  assert_eq(verdict("a*b", "a/b"), NoMatch)
  assert_eq(verdict("a/*", "a/b/c"), NoMatch)
}

///|
test "backslashes escape special characters" {
  assert_eq(verdict("\\#file", "#file"), Ignored)
  assert_eq(verdict("\\!file", "!file"), Ignored)
  assert_eq(verdict("\\*", "*"), Ignored)
  assert_eq(verdict("\\*", "x"), NoMatch)
  assert_eq(verdict("trailing\\ ", "trailing "), Ignored)
  assert_eq(verdict("back\\\\slash", "back\\slash"), Ignored)
  assert_eq(verdict("end\\", "end\\"), Ignored)
}

///|
test "comments, blank lines, trailing spaces and carriage returns are ignored" {
  assert_eq(verdict("# *.log\n\n   \n*.tmp  \r\n", "x.log"), NoMatch)
  assert_eq(verdict("# *.log\n\n   \n*.tmp  \r\n", "x.tmp"), Ignored)
  assert_eq(verdict("/\n!\n", "a"), NoMatch)
}

///|
test "matching is case sensitive" {
  assert_eq(verdict("Build", "build"), NoMatch)
}

///|
test "an empty rule set matches nothing" {
  assert_eq(verdict("", "a"), NoMatch)
}

///|
test "degenerate patterns and empty paths match nothing" {
  assert_eq(verdict("//", "a"), NoMatch)
  assert_eq(verdict("*", ""), NoMatch)
  assert_eq(verdict("*", "/"), NoMatch)
}

///|
fn in_tree(patterns : String, path : String) -> @gitignore.Verdict {
  @gitignore.Rules::parse(patterns).verdict_in_tree(path)
}

///|
test "a directory pattern decides for everything below it" {
  assert_eq(in_tree("spec/", "src/spec/a.kt"), Ignored)
  assert_eq(in_tree("spec/", "src/spec/deep/er/a.kt"), Ignored)
  assert_eq(in_tree("spec/", "src/main/a.kt"), NoMatch)
  assert_eq(in_tree("/spec/", "src/spec/a.kt"), NoMatch)
}

///|
test "a file pattern decides for the file itself" {
  assert_eq(in_tree("*Spec.kt", "src/FooSpec.kt"), Ignored)
  assert_eq(in_tree("*Spec.kt", "src/Foo.kt"), NoMatch)
}

///|
test "the deepest decided level wins so exceptions can be carved out" {
  assert_eq(in_tree("spec/\n!spec/helpers/", "spec/helpers/a.kt"), Allowed)
  assert_eq(in_tree("spec/\n!spec/helpers/", "spec/other/a.kt"), Ignored)
  assert_eq(in_tree("spec/**\n!spec/helpers/**", "spec/helpers/a.kt"), Allowed)
  assert_eq(
    in_tree("**/tests/**\n!legacy/tests/**", "legacy/tests/a.kt"),
    Allowed,
  )
  assert_eq(in_tree("**/tests/**\n!legacy/tests/**", "new/tests/a.kt"), Ignored)
}

///|
test "a path with no decision at any level has no verdict" {
  assert_eq(in_tree("", "a/b/c.kt"), NoMatch)
  assert_eq(in_tree("x/", ""), NoMatch)
}

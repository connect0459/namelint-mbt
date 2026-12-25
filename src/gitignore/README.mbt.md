# gitignore

Matcher for one `.gitignore` file, following git's pattern rules. Pure: reading files and walking directories are the caller's job.

| Item | Description |
| :--- | :--- |
| `Rules::parse(text)` | Parses the text of one `.gitignore` |
| `Rules::verdict_in_tree(path)` | Classifies a file by its own path and every ancestor directory; the deepest level with an opinion wins, so `spec/` followed by `!spec/helpers/` can carve out an exception. Used to mark test code |
| `Rules::verdict(path, is_dir?)` | `Ignored`, `Allowed` (a `!` pattern matched last) or `NoMatch` for a path relative to the file's directory, written with `/` |

Supported: `*`, `?`, `[...]` (ranges, `!` / `^` negation), `**` (`**/x`, `a/**/b`, `a/**`), a leading or inner `/` that anchors a pattern, a trailing `/` for directories only, `!` negation (the last matching pattern wins), `\` escapes, comments, blank lines, trailing spaces and CRLF line ends. Matching is case sensitive.

Callers combine several files: the verdict of the deepest file that has an opinion decides, and an ignored directory is not entered, so a file below it cannot be re-included (git behaves the same way).

## Examples

Parse the text of a `.gitignore` and classify paths:

```mbt check
///|
test {
  let rules = @gitignore.Rules::parse("*.log\n!keep.log\nbuild/\n")
  assert_true(rules.verdict("logs/debug.log") == Ignored)
  assert_true(rules.verdict("keep.log") == Allowed)
  assert_true(rules.verdict("src/main.kt") == NoMatch)
  assert_true(rules.verdict("build", is_dir=true) == Ignored)
}
```

`verdict_in_tree` also considers the ancestor directories of a file:

```mbt check
///|
test {
  let rules = @gitignore.Rules::parse("spec/\n!spec/helpers/\n")
  assert_true(rules.verdict_in_tree("spec/user_spec.php") == Ignored)
  assert_true(rules.verdict_in_tree("spec/helpers/factory.php") == Allowed)
}
```

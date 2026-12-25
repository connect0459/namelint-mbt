# identifier

Value object for source-code identifiers: splits a raw name into words and classifies its naming convention.

## API

| Item | Description |
| :--- | :--- |
| `Identifier::new(raw)` | Total constructor; never fails (an empty name has no words) |
| `Identifier::raw()` | Original spelling |
| `Identifier::words()` | Words with original casing, e.g. `HTTPServer` → `[HTTP, Server]` |
| `Identifier::lower_words()` | Lowercased words, independent of the casing style |
| `Identifier::convention()` | `Lowercase`, `Uppercase`, `Camel`, `Pascal`, `Snake`, `ScreamingSnake`, or `Mixed` |

## Splitting rules

- `_` and `-` are separators and never produce empty words.
- A word starts at a lower-to-upper boundary (`userName`).
- An acronym stays whole until the next capitalized word (`HTTPServer`, `parseURL`).
- Digit runs are independent words (`user2fa` → `user`, `2`, `fa`).

## Examples

Split a name into words and classify its convention:

```mbt check
///|
test {
  let identifier = @identifier.Identifier::new("parseHTTPResponse2")
  assert_eq(identifier.words(), ["parse", "HTTP", "Response", "2"])
  assert_eq(identifier.lower_words(), ["parse", "http", "response", "2"])
  assert_true(identifier.convention() == Camel)
  assert_true(
    @identifier.Identifier::new("MAX_RETRY_COUNT").convention() ==
    ScreamingSnake,
  )
}
```

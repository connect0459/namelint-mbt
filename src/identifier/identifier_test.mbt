///|
fn words_of(raw : String) -> Array[String] {
  @identifier.Identifier::new(raw).words()
}

///|
test "camelCase names are split at lower-to-upper boundaries" {
  assert_eq(words_of("userName"), ["user", "Name"])
}

///|
test "PascalCase names are split into capitalized words" {
  assert_eq(words_of("UserAccountService"), ["User", "Account", "Service"])
}

///|
test "snake_case names are split at underscores" {
  assert_eq(words_of("user_account_id"), ["user", "account", "id"])
}

///|
test "SCREAMING_SNAKE_CASE names are split at underscores" {
  assert_eq(words_of("MAX_RETRY_COUNT"), ["MAX", "RETRY", "COUNT"])
}

///|
test "a leading acronym stays whole before the next capitalized word" {
  assert_eq(words_of("HTTPServer"), ["HTTP", "Server"])
}

///|
test "a trailing acronym stays whole" {
  assert_eq(words_of("parseURL"), ["parse", "URL"])
}

///|
test "an acronym between words stays whole" {
  assert_eq(words_of("userIDList"), ["user", "ID", "List"])
}

///|
test "digits form their own words" {
  assert_eq(words_of("user2fa"), ["user", "2", "fa"])
  assert_eq(words_of("userID2FA"), ["user", "ID", "2", "FA"])
}

///|
test "leading and repeated underscores do not produce empty words" {
  assert_eq(words_of("__init__"), ["init"])
  assert_eq(words_of("a__b"), ["a", "b"])
}

///|
test "a single-letter name is one word" {
  assert_eq(words_of("i"), ["i"])
}

///|
test "an empty name has no words" {
  assert_eq(words_of(""), [])
}

///|
test "the raw spelling is preserved" {
  assert_eq(@identifier.Identifier::new("parseURL").raw(), "parseURL")
}

///|
test "lowercased words ignore the original casing style" {
  assert_eq(@identifier.Identifier::new("HTTPServer").lower_words(), [
    "http", "server",
  ])
  assert_eq(@identifier.Identifier::new("http_server").lower_words(), [
    "http", "server",
  ])
}

///|
test "naming convention is recognized for each style" {
  let convention = fn(raw : String) {
    @identifier.Identifier::new(raw).convention()
  }
  assert_eq(convention("userName"), Camel)
  assert_eq(convention("UserName"), Pascal)
  assert_eq(convention("HTTPServer"), Pascal)
  assert_eq(convention("user_name"), Snake)
  assert_eq(convention("MAX_COUNT"), ScreamingSnake)
  assert_eq(convention("name"), Lowercase)
  assert_eq(convention("URL"), Uppercase)
  assert_eq(convention("user_Name"), Mixed)
  assert_eq(convention("Max_count"), Mixed)
  assert_eq(convention(""), Mixed)
}

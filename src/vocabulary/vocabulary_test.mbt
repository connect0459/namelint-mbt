///|
fn error_of(text : String) -> String {
  try {
    ignore(@vocabulary.Vocabulary::parse(text))
    "accepted"
  } catch {
    Invalid(message) => message
  }
}

///|
test "an empty object is an empty vocabulary" {
  let vocabulary = @vocabulary.Vocabulary::parse("{}")
  assert_eq(vocabulary.synonyms().length(), 0)
  assert_eq(vocabulary.allowed_abbreviations(), [])
  assert_eq(vocabulary.abbreviations(), [])
  assert_eq(vocabulary.acronyms(), [])
}

///|
test "all sections are read and words are lowercased" {
  let vocabulary = @vocabulary.Vocabulary::parse(
    (
      #|{
      #|  "synonyms": [{"canonical": "Delete", "aliases": ["Remove", "erase"]}],
      #|  "allowed_abbreviations": ["Msg", "ctx"],
      #|  "abbreviations": {"AP": "accountsPayable"},
      #|  "acronyms": ["KYC"]
      #|}
    ),
  )
  let groups = vocabulary.synonyms()
  assert_eq(groups.length(), 1)
  assert_eq(groups[0].canonical(), "delete")
  assert_eq(groups[0].aliases(), ["remove", "erase"])
  assert_eq(vocabulary.allowed_abbreviations(), ["msg", "ctx"])
  assert_eq(vocabulary.abbreviations(), [("ap", "accountsPayable")])
  assert_eq(vocabulary.acronyms(), ["kyc"])
}

///|
test "the empty vocabulary has no entries" {
  let vocabulary = @vocabulary.Vocabulary::empty()
  assert_eq(vocabulary.synonyms().length(), 0)
  assert_eq(vocabulary.acronyms(), [])
}

///|
test "vocabularies can be built from code" {
  let group = @vocabulary.SynonymGroup::new("start", ["begin"])
  let vocabulary = @vocabulary.Vocabulary::new(synonyms=[group], acronyms=[
    "kyc",
  ])
  assert_eq(vocabulary.synonyms()[0].aliases(), ["begin"])
  assert_eq(vocabulary.acronyms(), ["kyc"])
}

///|
test "malformed JSON is rejected with a reason" {
  assert_eq(error_of("{").has_prefix("Invalid JSON"), true)
}

///|
test "the root must be an object and keys must be known" {
  assert_eq(error_of("[]"), "The vocabulary must be a JSON object")
  assert_eq(error_of("{\"synonym\": []}"), "Unknown key `synonym`")
}

///|
test "sections must have the expected shapes" {
  assert_eq(
    error_of("{\"synonyms\": {}}"),
    "`synonyms` must be an array of objects",
  )
  assert_eq(
    error_of("{\"synonyms\": [1]}"),
    "`synonyms` must be an array of objects",
  )
  assert_eq(
    error_of("{\"synonyms\": [{\"canonical\": 1, \"aliases\": []}]}"),
    "Each synonym group needs a string `canonical` and an array of string `aliases`",
  )
  assert_eq(
    error_of("{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [1]}]}"),
    "Each synonym group needs a string `canonical` and an array of string `aliases`",
  )
  assert_eq(
    error_of("{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": \"x\"}]}"),
    "Each synonym group needs a string `canonical` and an array of string `aliases`",
  )
  assert_eq(
    error_of("{\"allowed_abbreviations\": \"msg\"}"),
    "`allowed_abbreviations` must be an array of strings",
  )
  assert_eq(
    error_of("{\"acronyms\": [1]}"),
    "`acronyms` must be an array of strings",
  )
  assert_eq(
    error_of("{\"abbreviations\": []}"),
    "`abbreviations` must be an object of strings",
  )
  assert_eq(
    error_of("{\"abbreviations\": {\"ap\": 1}}"),
    "`abbreviations` must be an object of strings",
  )
}

///|
test "words must be non-empty and free of whitespace" {
  assert_eq(
    error_of("{\"allowed_abbreviations\": [\"\"]}"),
    "Words must be non-empty and contain no whitespace: ``",
  )
  assert_eq(
    error_of("{\"acronyms\": [\"a b\"]}"),
    "Words must be non-empty and contain no whitespace: `a b`",
  )
}

///|
test "a word cannot belong to two synonym groups or to itself" {
  assert_eq(
    error_of("{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [\"a\"]}]}"),
    "`a` cannot be an alias of itself",
  )
  assert_eq(
    error_of(
      "{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [\"x\"]}, {\"canonical\": \"b\", \"aliases\": [\"x\"]}]}",
    ),
    "`x` is defined more than once in `synonyms`",
  )
  assert_eq(
    error_of(
      "{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [\"b\"]}, {\"canonical\": \"b\", \"aliases\": [\"c\"]}]}",
    ),
    "`b` is defined more than once in `synonyms`",
  )
}

///|
test "allowed names keep their casing and boolean prefixes are lowercased" {
  let vocabulary = @vocabulary.Vocabulary::parse(
    (
      #|{"allowed_names": ["sdkInt", "IDependencies"], "boolean_prefixes": ["Use", "enable"]}
    ),
  )
  assert_eq(vocabulary.allowed_names(), ["sdkInt", "IDependencies"])
  assert_eq(vocabulary.boolean_prefixes(), ["use", "enable"])
  let empty = @vocabulary.Vocabulary::empty()
  assert_eq(empty.allowed_names(), [])
  assert_eq(empty.boolean_prefixes(), [])
}

///|
test "vocabularies built from code can carry allowed names and prefixes" {
  let vocabulary = @vocabulary.Vocabulary::new(allowed_names=["sdkInt"], boolean_prefixes=[
    "use",
  ])
  assert_eq(vocabulary.allowed_names(), ["sdkInt"])
  assert_eq(vocabulary.boolean_prefixes(), ["use"])
}

///|
test "allowed names and boolean prefixes must be arrays of valid words" {
  assert_eq(
    error_of("{\"allowed_names\": \"sdkInt\"}"),
    "`allowed_names` must be an array of strings",
  )
  assert_eq(
    error_of("{\"allowed_names\": [1]}"),
    "`allowed_names` must be an array of strings",
  )
  assert_eq(
    error_of("{\"allowed_names\": [\"a b\"]}"),
    "Words must be non-empty and contain no whitespace: `a b`",
  )
  assert_eq(
    error_of("{\"boolean_prefixes\": [\"\"]}"),
    "Words must be non-empty and contain no whitespace: ``",
  )
}

///|
test "a vocabulary can be read from an already parsed JSON value" {
  let json = @json.parse("{\"acronyms\": [\"KYC\"]}")
  assert_eq(@vocabulary.Vocabulary::from_json(json).acronyms(), ["kyc"])
  let not_an_object = @json.parse("[]")
  let invalid = try {
    ignore(@vocabulary.Vocabulary::from_json(not_an_object))
    "accepted"
  } catch {
    Invalid(message) => message
  }
  assert_eq(invalid, "The vocabulary must be a JSON object")
}

///|
test "a synonym group can be limited to kinds and to the first word" {
  let vocabulary = @vocabulary.Vocabulary::parse(
    (
      #|{"synonyms": [
      #|  {"canonical": "show", "aliases": ["display"], "kinds": ["function", "Parameter"], "position": "first"},
      #|  {"canonical": "delete", "aliases": ["remove"]}
      #|]}
    ),
  )
  let groups = vocabulary.synonyms()
  assert_eq(groups[0].kinds(), ["function", "parameter"])
  assert_eq(groups[0].first_word_only(), true)
  assert_eq(groups[1].kinds(), [])
  assert_eq(groups[1].first_word_only(), false)
  let explicit_any = @vocabulary.Vocabulary::parse(
    "{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [\"b\"], \"position\": \"any\"}]}",
  )
  assert_eq(explicit_any.synonyms()[0].first_word_only(), false)
}

///|
test "synonym groups built from code can carry kinds and a position" {
  let group = @vocabulary.SynonymGroup::new(
    "start",
    ["begin"],
    kinds=["function"],
    first_word_only=true,
  )
  assert_eq(group.kinds(), ["function"])
  assert_eq(group.first_word_only(), true)
}

///|
test "kinds and position are validated" {
  assert_eq(
    error_of(
      "{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [\"b\"], \"kinds\": [\"method\"]}]}",
    ),
    "Unknown kind `method`; use function, type, variable, parameter or constant",
  )
  assert_eq(
    error_of(
      "{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [\"b\"], \"kinds\": \"function\"}]}",
    ),
    "`kinds` must be an array of strings",
  )
  assert_eq(
    error_of(
      "{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [\"b\"], \"kinds\": [1]}]}",
    ),
    "`kinds` must be an array of strings",
  )
  assert_eq(
    error_of(
      "{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [\"b\"], \"position\": \"last\"}]}",
    ),
    "`position` must be \"first\" or \"any\"",
  )
  assert_eq(
    error_of(
      "{\"synonyms\": [{\"canonical\": \"a\", \"aliases\": [\"b\"], \"extra\": 1}]}",
    ),
    "Unknown key `extra` in a synonym group",
  )
}

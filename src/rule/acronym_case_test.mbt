///|
fn classes(names : Array[String]) -> Array[@declaration.Declaration] {
  names.map(fn(name) { declaration_named(name, kind=Class) })
}

///|
test "mixed acronym casing across declarations is reported on the later style" {
  let rule = @rule.AcronymCase::new()
  assert_eq(violations(rule, classes(["XmlParser", "XMLWriter"])), [
    "XMLWriter: Acronym casing is inconsistent: `XML` here, but `Xml` is used elsewhere",
  ])
}

///|
test "the majority casing is the reference" {
  let rule = @rule.AcronymCase::new()
  assert_eq(
    violations(rule, classes(["HTTPRequest", "HttpClient", "HttpServer"])),
    [
      "HTTPRequest: Acronym casing is inconsistent: `HTTP` here, but `Http` is used elsewhere",
    ],
  )
}

///|
test "consistent acronym casing is accepted" {
  let rule = @rule.AcronymCase::new()
  assert_eq(violations(rule, classes(["XMLParser", "XMLWriter"])), [])
  assert_eq(violations(rule, classes(["XmlParser", "XmlWriter"])), [])
}

///|
test "a lowercase leading word of a camelCase name does not count as a style" {
  let rule = @rule.AcronymCase::new()
  assert_eq(
    violations(rule, [
      declaration_named("xmlParser"),
      declaration_named("XMLWriter", kind=Class),
    ]),
    [],
  )
}

///|
test "snake_case and SCREAMING_SNAKE_CASE names are not compared" {
  let rule = @rule.AcronymCase::new()
  assert_eq(
    violations(rule, [
      declaration_named("xml_parser"),
      declaration_named("MAX_XML_DEPTH"),
      declaration_named("XmlWriter", kind=Class),
    ]),
    [],
  )
}

///|
test "identifier suffixes follow the same rule" {
  let rule = @rule.AcronymCase::new()
  assert_eq(
    violations(rule, [
      declaration_named("userId"),
      declaration_named("accountID"),
    ]),
    [
      "accountID: Acronym casing is inconsistent: `ID` here, but `Id` is used elsewhere",
    ],
  )
}

///|
test "words that are not known acronyms are ignored" {
  let rule = @rule.AcronymCase::new()
  assert_eq(violations(rule, classes(["FooBar", "FOOBaz"])), [])
}

///|
test "callers can supply their own acronyms" {
  let rule = @rule.AcronymCase::new(acronyms=["kyc"])
  assert_eq(violations(rule, classes(["KycForm", "KYCResult"])), [
    "KYCResult: Acronym casing is inconsistent: `KYC` here, but `Kyc` is used elsewhere",
  ])
  assert_eq(violations(rule, classes(["XmlParser", "XMLWriter"])), [])
}

///|
test "an upper-case majority makes capitalized acronyms the exception" {
  let rule = @rule.AcronymCase::new()
  assert_eq(
    violations(rule, classes(["XMLParser", "XmlClient", "XMLWriter"])),
    [
      "XmlClient: Acronym casing is inconsistent: `Xml` here, but `XML` is used elsewhere",
    ],
  )
}

///|
test "extra acronyms extend the built-in list" {
  let rule = @rule.AcronymCase::new(extra=["kyc"])
  assert_eq(
    violations(
      rule,
      classes(["KycForm", "KYCResult", "XmlParser", "XMLWriter"]),
    ),
    [
      "XMLWriter: Acronym casing is inconsistent: `XML` here, but `Xml` is used elsewhere",
      "KYCResult: Acronym casing is inconsistent: `KYC` here, but `Kyc` is used elsewhere",
    ],
  )
}

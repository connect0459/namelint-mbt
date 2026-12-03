///|
#derive(Eq, Debug)
pub(all) enum Language {
  Kotlin
  Swift
  Php
}

///|
pub fn default_rules(
  language : Language,
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
) -> Array[@rule.Configured] {
  let groups = vocabulary
    .synonyms()
    .map(fn(group) { (group.canonical(), group.aliases()) })
  let rules = [
    @rule.Configured::new(
      @rule.SingleLetterName::new(test_parameters=false),
      Warn,
    ),
    @rule.Configured::new(
      @rule.Abbreviation::new(
        extra=vocabulary.abbreviations(),
        allowed=vocabulary.allowed_abbreviations(),
      ),
      Warn,
    ),
    @rule.Configured::new(@rule.TypeMetadata::new(), Warn),
    @rule.Configured::new(
      @rule.BooleanPrefix::new(
        extra=vocabulary.boolean_prefixes(),
        parameters=language != Swift,
        test_parameters=false,
      ),
      Warn,
    ),
    @rule.Configured::new(@rule.NegatedBoolean::new(), Warn),
    @rule.Configured::new(
      @rule.AcronymCase::new(extra=vocabulary.acronyms()),
      Warn,
    ),
    @rule.Configured::new(@rule.Synonym::new(groups), Warn),
  ]
  match language {
    Php => rules
    Kotlin | Swift => {
      rules.insert(3, @rule.Configured::new(@rule.InterfaceSuffix::new(), Warn))
      rules
    }
  }
}

///|
fn scan(
  language : Language,
  source : String,
) -> Array[@declaration.Declaration] {
  match language {
    Kotlin => @kotlin.scan(source)
    Swift => @swift.scan(source)
    Php => @php.scan(source)
  }
}

///|
fn lint(
  language : Language,
  sources : Array[Source],
  vocabulary : @vocabulary.Vocabulary,
  rules : Array[@rule.Configured]?,
) -> Array[@rule.Diagnostic] {
  let declarations : Array[@declaration.Declaration] = []
  for source in sources {
    for declaration in scan(language, source.text) {
      declarations.push(
        declaration.with_file(source.path).with_test(source.in_test),
      )
    }
  }
  let configured = match rules {
    Some(rules) => rules
    None => default_rules(language, vocabulary~)
  }
  let allowed = vocabulary.allowed_names()
  @rule.run(declarations, configured).filter(fn(diagnostic) {
    !allowed.contains(diagnostic.name())
  })
}

///|
pub fn lint_kotlin(
  source : String,
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  lint(Kotlin, [Source::new("", Kotlin, source)], vocabulary, rules)
}

///|
pub fn lint_swift(
  source : String,
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  lint(Swift, [Source::new("", Swift, source)], vocabulary, rules)
}

///|
pub fn lint_php(
  source : String,
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  lint(Php, [Source::new("", Php, source)], vocabulary, rules)
}

///|
pub struct Source {
  priv path : String
  priv language : Language
  priv text : String
  priv in_test : Bool
}

///|
pub fn Source::new(path : String, language : Language, text : String) -> Source {
  { path, language, text, in_test: is_test_path(path), }
}

///|
pub fn is_test_path(path : String) -> Bool {
  let segments = path
    .split("/")
    .map(fn(segment) { segment.to_owned() })
    .collect()
  let file = segments[segments.length() - 1]
  let directories = segments[:segments.length() - 1]
  let in_test_directory = directories
    .iter()
    .any(fn(name) {
      name == "test" ||
      name == "tests" ||
      name == "Test" ||
      name == "Tests" ||
      name == "androidTest" ||
      (name.has_suffix("Tests") && name.length() > 5)
    })
  let stem = match file.rev_find(".") {
    Some(index) => file[:index].to_owned()
    None => file
  }
  in_test_directory ||
  (stem.has_suffix("Test") && stem.length() > 4) ||
  (stem.has_suffix("Tests") && stem.length() > 5)
}

///|
pub fn lint_sources(
  sources : Array[Source],
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  let diagnostics : Array[@rule.Diagnostic] = []
  for language in [Kotlin, Swift, Php] {
    let of_language = sources.filter(fn(source) { source.language == language })
    if !of_language.is_empty() {
      diagnostics.append(lint(language, of_language, vocabulary, rules))
    }
  }
  @rule.sort_by_position(diagnostics)
}

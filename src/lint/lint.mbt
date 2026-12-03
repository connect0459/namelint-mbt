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
    @rule.Configured::new(@rule.SingleLetterName::new(), Warn),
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
  sources : Array[(String, String)],
  vocabulary : @vocabulary.Vocabulary,
  rules : Array[@rule.Configured]?,
) -> Array[@rule.Diagnostic] {
  let declarations : Array[@declaration.Declaration] = []
  for source in sources {
    for declaration in scan(language, source.1) {
      declarations.push(declaration.with_file(source.0))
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
  lint(Kotlin, [("", source)], vocabulary, rules)
}

///|
pub fn lint_swift(
  source : String,
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  lint(Swift, [("", source)], vocabulary, rules)
}

///|
pub fn lint_php(
  source : String,
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  lint(Php, [("", source)], vocabulary, rules)
}

///|
pub struct Source {
  priv path : String
  priv language : Language
  priv text : String
}

///|
pub fn Source::new(path : String, language : Language, text : String) -> Source {
  { path, language, text, }
}

///|
pub fn lint_sources(
  sources : Array[Source],
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  let diagnostics : Array[@rule.Diagnostic] = []
  for language in [Kotlin, Swift, Php] {
    let of_language = sources
      .filter(fn(source) { source.language == language })
      .map(fn(source) { (source.path, source.text) })
    if !of_language.is_empty() {
      diagnostics.append(lint(language, of_language, vocabulary, rules))
    }
  }
  @rule.sort_by_position(diagnostics)
}

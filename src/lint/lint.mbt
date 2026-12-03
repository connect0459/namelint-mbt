///|
#derive(Eq, Debug)
pub(all) enum Language {
  Kotlin
  Swift
  Php
}

///|
pub struct Severities {
  priv global : Array[(String, @rule.Severity)]
  priv by_language : Array[(Language, Array[(String, @rule.Severity)])]
}

///|
pub fn Severities::new(
  global~ : Array[(String, @rule.Severity)] = [],
  by_language~ : Array[(Language, Array[(String, @rule.Severity)])] = [],
) -> Severities {
  { global, by_language, }
}

///|
fn find_severity(
  entries : Array[(String, @rule.Severity)],
  id : String,
) -> @rule.Severity? {
  let mut found : @rule.Severity? = None
  for entry in entries {
    if entry.0 == id {
      found = Some(entry.1)
    }
  }
  found
}

///|
fn Severities::resolve(
  self : Severities,
  language : Language,
  id : String,
  default : @rule.Severity,
) -> @rule.Severity {
  for entry in self.by_language {
    if entry.0 == language {
      match find_severity(entry.1, id) {
        Some(severity) => return severity
        None => ()
      }
    }
  }
  match find_severity(self.global, id) {
    Some(severity) => severity
    None => default
  }
}

///|
pub fn default_rules(
  language : Language,
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  severities~ : Severities = Severities::new(),
) -> Array[@rule.Configured] {
  let groups = vocabulary
    .synonyms()
    .map(fn(group) {
      @rule.SynonymGroup::new(
        group.canonical(),
        group.aliases(),
        kinds=group.kinds(),
        first_word_only=group.first_word_only(),
      )
    })
  let rules : Array[(&@rule.Rule, @rule.Severity)] = [
    (@rule.SingleLetterName::new(test_parameters=false), Warn),
    (
      @rule.Abbreviation::new(
        extra=vocabulary.abbreviations(),
        allowed=vocabulary.allowed_abbreviations(),
      ),
      Warn,
    ),
    (@rule.TypeMetadata::new(), Warn),
    (@rule.InterfaceSuffix::new(), if language == Php { Off } else { Warn }),
    (
      @rule.BooleanPrefix::new(
        extra=vocabulary.boolean_prefixes(),
        parameters=language != Swift,
        test_parameters=false,
      ),
      Warn,
    ),
    (@rule.NegatedBoolean::new(), Warn),
    (@rule.AcronymCase::new(extra=vocabulary.acronyms()), Warn),
    (@rule.Synonym::new(groups), Warn),
  ]
  rules.map(fn(entry) {
    let (rule, default) = entry
    @rule.Configured::new(
      rule,
      severities.resolve(language, rule.id(), default),
    )
  })
}

///|
pub fn rule_ids() -> Array[String] {
  default_rules(Kotlin).map(fn(configured) { configured.rule_id() })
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
  severities : Severities,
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
    None => default_rules(language, vocabulary~, severities~)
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
  severities~ : Severities = Severities::new(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  lint(Kotlin, [Source::new("", Kotlin, source)], vocabulary, severities, rules)
}

///|
pub fn lint_swift(
  source : String,
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  severities~ : Severities = Severities::new(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  lint(Swift, [Source::new("", Swift, source)], vocabulary, severities, rules)
}

///|
pub fn lint_php(
  source : String,
  vocabulary~ : @vocabulary.Vocabulary = @vocabulary.Vocabulary::empty(),
  severities~ : Severities = Severities::new(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  lint(Php, [Source::new("", Php, source)], vocabulary, severities, rules)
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
pub fn Source::with_test(self : Source, in_test : Bool) -> Source {
  { ..self, in_test, }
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
  severities~ : Severities = Severities::new(),
  rules? : Array[@rule.Configured],
) -> Array[@rule.Diagnostic] {
  let diagnostics : Array[@rule.Diagnostic] = []
  for language in [Kotlin, Swift, Php] {
    let of_language = sources.filter(fn(source) { source.language == language })
    if !of_language.is_empty() {
      diagnostics.append(
        lint(language, of_language, vocabulary, severities, rules),
      )
    }
  }
  @rule.sort_by_position(diagnostics)
}

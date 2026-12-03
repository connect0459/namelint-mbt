///|
pub suberror ConfigError {
  Invalid(String)
}

///|
pub struct Config {
  priv format : String?
  priv exclude : Array[String]
  priv gitignore : Bool?
  priv global_gitignore : Bool?
  priv tests : Array[String]
  priv vocabulary_path : String?
  priv vocabulary : @vocabulary.Vocabulary?
  priv severities : @lint.Severities
}

///|
pub fn Config::empty() -> Config {
  {
    format: None,
    exclude: [],
    gitignore: None,
    global_gitignore: None,
    tests: [],
    vocabulary_path: None,
    vocabulary: None,
    severities: @lint.Severities::new(),
  }
}

///|
pub fn Config::format(self : Config) -> String? {
  self.format
}

///|
pub fn Config::exclude(self : Config) -> Array[String] {
  self.exclude.copy()
}

///|
pub fn Config::gitignore(self : Config) -> Bool? {
  self.gitignore
}

///|
pub fn Config::global_gitignore(self : Config) -> Bool? {
  self.global_gitignore
}

///|
pub fn Config::tests(self : Config) -> Array[String] {
  self.tests.copy()
}

///|
pub fn Config::vocabulary_path(self : Config) -> String? {
  self.vocabulary_path
}

///|
pub fn Config::vocabulary(self : Config) -> @vocabulary.Vocabulary? {
  self.vocabulary
}

///|
pub fn Config::severities(self : Config) -> @lint.Severities {
  self.severities
}

///|
fn severity_of(id : String, value : Json) -> @rule.Severity raise ConfigError {
  match value {
    String("error") => Error
    String("warn") => Warn
    String("off") => Off
    _ => raise Invalid("Severity of `\{id}` must be error, warn or off")
  }
}

///|
fn rule_severities(
  value : Json,
) -> Array[(String, @rule.Severity)] raise ConfigError {
  let object = match value {
    Object(object) => object
    _ => raise Invalid("`rules` must be an object")
  }
  let known = @lint.rule_ids()
  let entries : Array[(String, @rule.Severity)] = []
  for id, severity in object {
    if !known.contains(id) {
      raise Invalid("Unknown rule `\{id}`")
    }
    entries.push((id, severity_of(id, severity)))
  }
  entries
}

///|
fn language_named(name : String) -> @lint.Language raise ConfigError {
  match name {
    "kotlin" => Kotlin
    "swift" => Swift
    "php" => Php
    _ => raise Invalid("Unknown language `\{name}`; use kotlin, swift or php")
  }
}

///|
fn language_overrides(
  value : Json,
) -> Array[(@lint.Language, Array[(String, @rule.Severity)])] raise ConfigError {
  let object = match value {
    Object(object) => object
    _ => raise Invalid("`languages` must be an object")
  }
  let entries : Array[(@lint.Language, Array[(String, @rule.Severity)])] = []
  for name, section in object {
    let language = language_named(name)
    let section_object = match section {
      Object(section_object) => section_object
      _ => raise Invalid("`languages.\{name}` must be an object")
    }
    let mut severities : Array[(String, @rule.Severity)] = []
    for key, rules in section_object {
      if key == "rules" {
        severities = rule_severities(rules)
      } else {
        raise Invalid("Unknown key `\{key}` in `languages.\{name}`")
      }
    }
    entries.push((language, severities))
  }
  entries
}

///|
fn strings(value : Json, key : String) -> Array[String] raise ConfigError {
  match value {
    Array(items) =>
      items.map(fn(item) raise ConfigError {
        match item {
          String(text) => text
          _ => raise Invalid("`\{key}` must be an array of strings")
        }
      })
    _ => raise Invalid("`\{key}` must be an array of strings")
  }
}

///|
pub fn Config::parse(text : String) -> Config raise ConfigError {
  let root = @json.parse(text) catch {
    error => raise Invalid("Invalid JSON: \{error}")
  }
  let object = match root {
    Object(object) => object
    _ => raise Invalid("The configuration must be a JSON object")
  }
  let mut format : String? = None
  let mut exclude : Array[String] = []
  let mut gitignore : Bool? = None
  let mut global_gitignore : Bool? = None
  let mut tests : Array[String] = []
  let mut vocabulary_path : String? = None
  let mut vocabulary : @vocabulary.Vocabulary? = None
  let mut global : Array[(String, @rule.Severity)] = []
  let mut by_language : Array[(@lint.Language, Array[(String, @rule.Severity)])] = []
  for key, value in object {
    match key {
      "format" =>
        match value {
          String("text") => format = Some("text")
          String("json") => format = Some("json")
          _ => raise Invalid("`format` must be \"text\" or \"json\"")
        }
      "exclude" => exclude = strings(value, key)
      "tests" => {
        let patterns = strings(value, key) catch {
          _ => raise Invalid("`tests` must be an array of non-empty patterns")
        }
        if patterns
          .iter()
          .any(fn(pattern) { pattern.is_empty() || pattern.contains("\n") }) {
          raise Invalid("`tests` must be an array of non-empty patterns")
        }
        tests = patterns
      }
      "globalGitignore" =>
        match value {
          True => global_gitignore = Some(true)
          False => global_gitignore = Some(false)
          _ => raise Invalid("`globalGitignore` must be true or false")
        }
      "gitignore" =>
        match value {
          True => gitignore = Some(true)
          False => gitignore = Some(false)
          _ => raise Invalid("`gitignore` must be true or false")
        }
      "vocabulary" =>
        match value {
          String(path) => vocabulary_path = Some(path)
          Object(_) =>
            vocabulary = Some(
              @vocabulary.Vocabulary::from_json(value) catch {
                Invalid(message) =>
                  raise Invalid("Invalid `vocabulary`: \{message}")
              },
            )
          _ => raise Invalid("`vocabulary` must be a path or an object")
        }
      "rules" => global = rule_severities(value)
      "languages" => by_language = language_overrides(value)
      _ => raise Invalid("Unknown key `\{key}`")
    }
  }
  {
    format,
    exclude,
    gitignore,
    global_gitignore,
    tests,
    vocabulary_path,
    vocabulary,
    severities: @lint.Severities::new(global~, by_language~),
  }
}

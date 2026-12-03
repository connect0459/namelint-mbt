///|
pub fn absolute_path(path : String) -> String {
  absolute(path).unwrap_or(path)
}

///|
pub fn is_test_source(
  path : String,
  rules : @gitignore.Rules?,
  base : String,
) -> Bool {
  let built_in = @lint.is_test_path(path)
  match rules {
    None => built_in
    Some(configured) => {
      let location = absolute_path(path)
      let prefix = if base.has_suffix("/") { base } else { base + "/" }
      if !location.has_prefix(prefix) {
        return built_in
      }
      match configured.verdict_in_tree(location[prefix.length():].to_owned()) {
        Ignored => true
        Allowed => false
        NoMatch => built_in
      }
    }
  }
}

///|
fn directory_of(file : String) -> String {
  match file.rev_find("/") {
    Some(0) => "/"
    Some(index) => file[:index].to_owned()
    None => "."
  }
}

///|
pub fn test_rules(
  config : @config.Config,
  config_path : String,
) -> (@gitignore.Rules?, String) {
  let patterns = config.tests()
  let rules = if patterns.is_empty() {
    None
  } else {
    Some(@gitignore.Rules::parse(patterns.join("\n")))
  }
  (rules, absolute_path(directory_of(config_path)))
}

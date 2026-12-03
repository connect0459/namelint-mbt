///|
#derive(Eq, Debug)
pub(all) enum Severity {
  Error
  Warn
  Off
}

///|
pub struct Diagnostic {
  priv rule_id : String
  priv severity : Severity
  priv message : String
  priv name : String
  priv line : Int32
  priv column : Int32
  priv file : String
}

///|
pub(open) trait Rule {
  fn id(Self) -> String
  fn check(Self, @declaration.Declaration) -> String? = _
  fn check_all(Self, Array[@declaration.Declaration]) -> Array[
    (@declaration.Declaration, String),
  ] = _
}

///|
impl Rule with fn check(_, _) {
  None
}

///|
impl Rule with fn check_all(self, declarations) {
  let violations : Array[(@declaration.Declaration, String)] = []
  for declaration in declarations {
    match self.check(declaration) {
      Some(message) => violations.push((declaration, message))
      None => ()
    }
  }
  violations
}

///|
pub struct Configured {
  priv rule : &Rule
  priv severity : Severity
}

///|
pub fn Configured::new(rule : &Rule, severity : Severity) -> Configured {
  { rule, severity, }
}

///|
pub fn Configured::rule_id(self : Configured) -> String {
  self.rule.id()
}

///|
pub fn Configured::severity(self : Configured) -> Severity {
  self.severity
}

///|
pub fn run(
  declarations : Array[@declaration.Declaration],
  configured : Array[Configured],
) -> Array[Diagnostic] {
  let diagnostics : Array[Diagnostic] = []
  for entry in configured {
    if entry.severity == Off {
      continue
    }
    for pair in entry.rule.check_all(declarations) {
      let (declaration, message) = pair
      diagnostics.push({
        rule_id: entry.rule.id(),
        severity: entry.severity,
        message,
        name: declaration.name().raw(),
        line: declaration.line(),
        column: declaration.column(),
        file: declaration.file(),
      })
    }
  }
  sort_by_position(diagnostics)
}

///|
pub fn sort_by_position(diagnostics : Array[Diagnostic]) -> Array[Diagnostic] {
  let indexed = diagnostics.mapi(fn(index, diagnostic) { (index, diagnostic) })
  indexed.sort_by(fn(a, b) {
    let (index_a, left) = a
    let (index_b, right) = b
    let by_file = left.file.lexical_compare(right.file)
    if by_file != 0 {
      return by_file
    }
    let by_line = left.line.compare(right.line)
    if by_line != 0 {
      return by_line
    }
    let by_column = left.column.compare(right.column)
    if by_column != 0 {
      return by_column
    }
    index_a.compare(index_b)
  })
  indexed.map(fn(pair) { pair.1 })
}

///|
pub struct SingleLetterName {
  priv allowed : Array[String]
  priv test_parameters : Bool
}

///|
pub fn SingleLetterName::new(
  allowed~ : Array[String] = [],
  test_parameters~ : Bool = true,
) -> SingleLetterName {
  { allowed: allowed.copy(), test_parameters, }
}

///|
pub impl Rule for SingleLetterName with fn id(_) {
  "single-letter-name"
}

///|
pub impl Rule for SingleLetterName with fn check(self, declaration) {
  if !self.test_parameters &&
    declaration.in_test() &&
    declaration.kind() == Parameter {
    return None
  }
  let raw = declaration.name().raw()
  if raw.char_length() == 1 && raw != "_" && !self.allowed.contains(raw) {
    Some("Single-letter name `\{raw}` does not say what it represents")
  } else {
    None
  }
}

///|
pub fn Diagnostic::rule_id(self : Diagnostic) -> String {
  self.rule_id
}

///|
pub fn Diagnostic::severity(self : Diagnostic) -> Severity {
  self.severity
}

///|
pub fn Diagnostic::message(self : Diagnostic) -> String {
  self.message
}

///|
pub fn Diagnostic::name(self : Diagnostic) -> String {
  self.name
}

///|
pub fn Diagnostic::line(self : Diagnostic) -> Int32 {
  self.line
}

///|
pub fn Diagnostic::column(self : Diagnostic) -> Int32 {
  self.column
}

///|
pub fn Diagnostic::file(self : Diagnostic) -> String {
  self.file
}

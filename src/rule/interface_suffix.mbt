///|
pub struct InterfaceSuffix {}

///|
pub fn InterfaceSuffix::new() -> InterfaceSuffix {
  InterfaceSuffix::{ }
}

///|
pub impl Rule for InterfaceSuffix with fn id(_) {
  "interface-suffix"
}

///|
pub impl Rule for InterfaceSuffix with fn check(_, declaration) {
  let words = declaration.name().words()
  if declaration.kind() == Protocol {
    return if words.length() >= 2 && words[words.length() - 1] == "Protocol" {
      Some("Protocol name should not carry a `Protocol` suffix")
    } else {
      None
    }
  }
  if declaration.kind() != Interface {
    return None
  }
  let raw = declaration.name().raw()
  if words.length() >= 2 && words[words.length() - 1] == "Interface" {
    return Some("Interface name should not carry an `Interface` suffix")
  }
  let chars = raw.to_array()
  if chars.length() >= 3 &&
    chars[0] == 'I' &&
    chars[1] >= 'A' &&
    chars[1] <= 'Z' &&
    chars[2] >= 'a' &&
    chars[2] <= 'z' {
    return Some("Interface name should not carry an `I` prefix")
  }
  None
}

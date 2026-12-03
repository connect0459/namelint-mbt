///|
#derive(Eq, Debug)
pub(all) enum Kind {
  Variable
  Function
  Class
  Object
  Interface
  Parameter
  Struct
  Enum
  EnumCase
  Protocol
  Trait
  Constant
  TypeAlias
}

///|
pub struct Declaration {
  priv name : @identifier.Identifier
  priv kind : Kind
  priv line : Int32
  priv column : Int32
  priv type_annotation : String?
  priv file : String
  priv in_test : Bool
}

///|
pub fn Declaration::new(
  name : String,
  kind : Kind,
  line : Int32,
  column : Int32,
  type_annotation? : String,
) -> Declaration {
  {
    name: @identifier.Identifier::new(name),
    kind,
    line,
    column,
    type_annotation,
    file: "",
    in_test: false,
  }
}

///|
pub fn Declaration::name(self : Declaration) -> @identifier.Identifier {
  self.name
}

///|
pub fn Declaration::kind(self : Declaration) -> Kind {
  self.kind
}

///|
pub fn Declaration::line(self : Declaration) -> Int32 {
  self.line
}

///|
pub fn Declaration::column(self : Declaration) -> Int32 {
  self.column
}

///|
pub fn Declaration::type_annotation(self : Declaration) -> String? {
  self.type_annotation
}

///|
pub fn Declaration::file(self : Declaration) -> String {
  self.file
}

///|
pub fn Declaration::with_file(self : Declaration, file : String) -> Declaration {
  { ..self, file, }
}

///|
pub fn Declaration::in_test(self : Declaration) -> Bool {
  self.in_test
}

///|
pub fn Declaration::with_test(
  self : Declaration,
  in_test : Bool,
) -> Declaration {
  { ..self, in_test, }
}

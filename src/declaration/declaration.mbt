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
struct Declaration {
  name : @identifier.Identifier
  kind : Kind
  line : Int32
  column : Int32
  type_annotation : String?
  file : String
  in_test : Bool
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

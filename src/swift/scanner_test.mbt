///|
fn kind_name(kind : @declaration.Kind) -> String {
  match kind {
    Variable => "Variable"
    Function => "Function"
    Class => "Class"
    Object => "Object"
    Interface => "Interface"
    Parameter => "Parameter"
    Struct => "Struct"
    Enum => "Enum"
    EnumCase => "EnumCase"
    Protocol => "Protocol"
    Trait => "Trait"
    Constant => "Constant"
    TypeAlias => "TypeAlias"
  }
}

///|
fn scan_summary(source : String) -> Array[String] {
  @swift.scan(source).map(fn(d) {
    let annotation = match d.type_annotation() {
      Some(t) => ":" + t
      None => ""
    }
    "\{kind_name(d.kind())} \{d.name().raw()}\{annotation} @\{d.line()}:\{d.column()}"
  })
}

///|
test "let and var bindings are collected with their position" {
  assert_eq(scan_summary("let count = 1\nvar total: Int = 2"), [
    "Variable count @1:5", "Variable total:Int @2:5",
  ])
}

///|
test "collection and optional types are kept as written" {
  assert_eq(scan_summary("var cache: [String: Int]? = nil"), [
    "Variable cache:[String:Int]? @1:5",
  ])
}

///|
test "Bool annotations are normalized to Boolean" {
  assert_eq(scan_summary("var isReady: Bool = false\nlet found: Bool? = nil"), [
    "Variable isReady:Boolean @1:5", "Variable found:Boolean? @2:5",
  ])
}

///|
test "opaque types keep the space between words" {
  assert_eq(scan_summary("var body: some View {\n  Text(\"hi\")\n}"), [
    "Variable body:some View @1:5",
  ])
}

///|
test "tuple patterns yield every component name" {
  assert_eq(scan_summary("let (first, second) = pair"), [
    "Variable first @1:6", "Variable second @1:13",
  ])
}

///|
test "optional and pattern bindings yield their names" {
  assert_eq(
    scan_summary(
      "if let value = maybe {}\nguard let other = maybe else { return }\nswitch x { case let .some(inner): break default: break }",
    ),
    ["Variable value @1:8", "Variable other @2:11"],
  )
}

///|
test "wildcard bindings are not names" {
  assert_eq(scan_summary("let _ = compute()"), [])
}

///|
test "attributes and modifiers before a property are skipped" {
  assert_eq(scan_summary("@State private var count: Int = 0"), [
    "Variable count:Int @1:20",
  ])
}

///|
test "functions yield their name, return type and parameters" {
  assert_eq(
    scan_summary("func isReady(timeout: Int, retry: Bool = false) -> Bool {}"),
    [
      "Function isReady:Boolean @1:6", "Parameter timeout:Int @1:14", "Parameter retry:Boolean @1:28",
    ],
  )
}

///|
test "the internal parameter name is the declared name" {
  assert_eq(
    scan_summary("func move(from source: String, _ target: String, to: Int) {}"),
    [
      "Function move @1:6", "Parameter source:String @1:16", "Parameter target:String @1:34",
      "Parameter to:Int @1:50",
    ],
  )
}

///|
test "generic throwing functions yield the plain return type" {
  assert_eq(
    scan_summary("func load<T>(id: Int) async throws -> T where T: Codable {}"),
    ["Function load:T @1:6", "Parameter id:Int @1:14"],
  )
}

///|
test "function type parameters do not leak their inner names" {
  assert_eq(scan_summary("func run(block: (Int) -> Void) {}"), [
    "Function run @1:6", "Parameter block:(Int)->Void @1:10",
  ])
}

///|
test "initializers yield their parameters" {
  assert_eq(
    scan_summary("init(name: String, age: Int) {}\ninit?(value: Int) {}"),
    [
      "Parameter name:String @1:6", "Parameter age:Int @1:20", "Parameter value:Int @2:7",
    ],
  )
}

///|
test "type declarations map to their kinds" {
  assert_eq(
    scan_summary(
      "class Account {}\nstruct Point {}\nenum Mode {}\nactor Store {}\nprotocol Clock {}",
    ),
    [
      "Class Account @1:7", "Struct Point @2:8", "Enum Mode @3:6", "Class Store @4:7",
      "Protocol Clock @5:10",
    ],
  )
}

///|
test "class members declared with the class keyword are not types" {
  assert_eq(
    scan_summary(
      "class Foo {\nclass func make() {}\nclass var shared: Foo { Foo() }\n}",
    ),
    ["Class Foo @1:7", "Function make @2:12", "Variable shared:Foo @3:11"],
  )
}

///|
test "enum cases are collected including lists, payloads and raw values" {
  assert_eq(
    scan_summary(
      "enum Direction {\n  case north, south\n  case east(Int), west = 4\n}",
    ),
    [
      "Enum Direction @1:6", "EnumCase north @2:8", "EnumCase south @2:15", "EnumCase east @3:8",
      "EnumCase west @3:19",
    ],
  )
}

///|
test "switch cases inside enum members are not enum cases" {
  let source =
    #|enum E {
    #|  case a
    #|  func g(v: Int) { switch v { case 1: return default: return } }
    #|}
  assert_eq(scan_summary(source), [
    "Enum E @1:6", "EnumCase a @2:8", "Function g @3:8", "Parameter v:Int @3:10",
  ])
}

///|
test "type aliases are collected" {
  assert_eq(
    scan_summary(
      "typealias Handler = (Int) -> Void\ntypealias Pair<T> = (T, T)",
    ),
    ["TypeAlias Handler @1:11", "TypeAlias Pair @2:11"],
  )
}

///|
test "extensions and operators add no names of their own" {
  assert_eq(
    scan_summary(
      "extension Foo { var size: Int { 1 } }\nstatic func == (lhs: Foo, rhs: Foo) -> Bool",
    ),
    ["Variable size:Int @1:21"],
  )
}

///|
test "member access to keywords is not a declaration" {
  assert_eq(
    scan_summary("let made = Foo.init(name: n)\nlet kind = Foo.class"),
    ["Variable made @1:5", "Variable kind @2:5"],
  )
}

///|
test "comments and string literals never produce declarations" {
  let source =
    #|// let hidden = 1
    #|/* func hidden() /* nested */ let also = 2 */
    #|let text = "let inString = \(compute("x")) var more"
    #|let multi = """
    #|let inMulti = 3
    #|"""
    #|let last = 1
  assert_eq(scan_summary(source), [
    "Variable text @3:5", "Variable multi @4:5", "Variable last @7:5",
  ])
}

///|
test "backticked names are reported without the backticks" {
  assert_eq(scan_summary("var `default`: Int = 0"), [
    "Variable default:Int @1:6",
  ])
}

///|
test "truncated declarations are tolerated" {
  assert_eq(scan_summary("let"), [])
  assert_eq(scan_summary("let x:"), ["Variable x @1:5"])
  assert_eq(scan_summary("func"), [])
  assert_eq(scan_summary("func ("), [])
  assert_eq(scan_summary("enum"), [])
  assert_eq(scan_summary("enum E { case"), ["Enum E @1:6"])
  assert_eq(scan_summary("typealias"), [])
  assert_eq(scan_summary("actor"), [])
  assert_eq(scan_summary("init"), [])
}

///|
test "default values containing calls do not hide later parameters" {
  assert_eq(scan_summary("func f(a: Int = g(1), b: Int) {}"), [
    "Function f @1:6", "Parameter a:Int @1:8", "Parameter b:Int @1:23",
  ])
}

///|
test "actors with conformances are types and a plain actor word is not" {
  assert_eq(
    scan_summary("actor Store: Sendable {}\nactor Box<T> {}\nlet actor = 1"),
    ["Class Store @1:7", "Class Box @2:7", "Variable actor @3:5"],
  )
}

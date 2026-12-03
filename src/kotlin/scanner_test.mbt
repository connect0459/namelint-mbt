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
  @kotlin.scan(source).map(fn(d) {
    let annotation = match d.type_annotation() {
      Some(t) => ":" + t
      None => ""
    }
    "\{kind_name(d.kind())} \{d.name().raw()}\{annotation} @\{d.line()}:\{d.column()}"
  })
}

///|
test "val and var declarations are collected with their position" {
  assert_eq(scan_summary("val count = 1\nvar total = 2"), [
    "Variable count @1:5", "Variable total @2:5",
  ])
}

///|
test "explicit type annotations on properties are kept" {
  assert_eq(scan_summary("val names: List<String> = emptyList()"), [
    "Variable names:List<String> @1:5",
  ])
}

///|
test "a property without a type annotation has none" {
  assert_eq(scan_summary("val x = 1"), ["Variable x @1:5"])
}

///|
test "extension property names skip the receiver type" {
  assert_eq(scan_summary("val String.lastChar: Char get() = last()"), [
    "Variable lastChar:Char @1:12",
  ])
}

///|
test "destructuring declarations yield every component name" {
  assert_eq(scan_summary("val (first, second) = pair"), [
    "Variable first @1:6", "Variable second @1:13",
  ])
}

///|
test "functions yield their name, return type and parameters" {
  assert_eq(
    scan_summary(
      "fun isReady(timeout: Int, retry: Boolean = false): Boolean {}",
    ),
    [
      "Function isReady:Boolean @1:5", "Parameter timeout:Int @1:13", "Parameter retry:Boolean @1:27",
    ],
  )
}

///|
test "generic and extension functions yield the plain function name" {
  assert_eq(scan_summary("fun <T> List<T>.second(): T = this[1]"), [
    "Function second:T @1:17",
  ])
}

///|
test "parameter modifiers and annotations are not names" {
  assert_eq(
    scan_summary(
      "fun log(vararg parts: String, @Suppress(\"x\") tag: String) {}",
    ),
    [
      "Function log @1:5", "Parameter parts:String @1:16", "Parameter tag:String @1:46",
    ],
  )
}

///|
test "function type parameters do not leak their inner names" {
  assert_eq(scan_summary("fun run(block: (value: Int) -> Unit) {}"), [
    "Function run @1:5", "Parameter block:(value:Int)->Unit @1:9",
  ])
}

///|
test "classes, objects and interfaces yield their names" {
  assert_eq(
    scan_summary(
      "class Account\nobject Registry\ninterface Clock\nenum class Mode\ndata class Point(val x: Int, y: Int)",
    ),
    [
      "Class Account @1:7", "Object Registry @2:8", "Interface Clock @3:11", "Class Mode @4:12",
      "Class Point @5:12", "Parameter x:Int @5:22", "Parameter y:Int @5:30",
    ],
  )
}

///|
test "functional interfaces are interfaces, not functions" {
  assert_eq(scan_summary("fun interface Handler { fun handle() }"), [
    "Interface Handler @1:15", "Function handle @1:29",
  ])
}

///|
test "anonymous objects and companions have no name" {
  assert_eq(
    scan_summary(
      "class A { companion object { } }\nval o = object : Runnable {}",
    ),
    ["Class A @1:7", "Variable o @2:5"],
  )
}

///|
test "class references are not declarations" {
  assert_eq(scan_summary("val type = Foo::class"), ["Variable type @1:5"])
}

///|
test "comments and string literals never produce declarations" {
  let source =
    #|// val hidden = 1
    #|/* fun hidden() /* nested */ val also = 2 */
    #|val text = "val inString = 1 ${val inTemplate = 2}"
    #|val raw = """
    #|val inRaw = 3
    #|"""
    #|val ch = 'v'
  assert_eq(scan_summary(source), [
    "Variable text @3:5", "Variable raw @4:5", "Variable ch @7:5",
  ])
}

///|
test "backticked names are reported without the backticks" {
  assert_eq(scan_summary("fun `works as expected`() {}"), [
    "Function works as expected @1:6",
  ])
}

///|
test "truncated declarations are tolerated" {
  assert_eq(scan_summary("val x:"), ["Variable x @1:5"])
  assert_eq(scan_summary("val x: = 1"), ["Variable x @1:5"])
  assert_eq(scan_summary("val"), [])
  assert_eq(scan_summary("val a."), ["Variable a @1:5"])
  assert_eq(scan_summary("val 1 = 2"), [])
  assert_eq(scan_summary("fun"), [])
  assert_eq(scan_summary("val a = 1 /"), ["Variable a @1:5"])
}

///|
test "anonymous functions yield only their parameters" {
  assert_eq(scan_summary("val f = fun(value: Int) {}"), [
    "Variable f @1:5", "Parameter value:Int @1:13",
  ])
}

///|
test "default values containing calls do not hide later parameters" {
  assert_eq(scan_summary("fun f(a: Int = g(1), b: Int) {}"), [
    "Function f @1:5", "Parameter a:Int @1:7", "Parameter b:Int @1:22",
  ])
}

///|
test "multi-line block comments and escaped quotes keep positions accurate" {
  let source = "/* one\ntwo */\nval a = \"say \\\"hi\\\"\"\nval b = 1"
  assert_eq(scan_summary(source), ["Variable a @3:5", "Variable b @4:5"])
}

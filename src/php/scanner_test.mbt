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
  @php.scan("<?php\n" + source).map(fn(d) {
    let annotation = match d.type_annotation() {
      Some(t) => ":" + t
      None => ""
    }
    "\{kind_name(d.kind())} \{d.name().raw()}\{annotation} @\{d.line()}:\{d.column()}"
  })
}

///|
test "classes, interfaces, traits and enums yield their names" {
  assert_eq(
    scan_summary(
      "abstract class Account {}\ninterface Clock {}\ntrait Loggable {}\nenum Mode {}",
    ),
    [
      "Class Account @2:16", "Interface Clock @3:11", "Trait Loggable @4:7", "Enum Mode @5:6",
    ],
  )
}

///|
test "functions yield their name, normalized return type and typed parameters" {
  assert_eq(
    scan_summary("function isReady(int $timeout, ?bool $retry = null): bool {}"),
    [
      "Function isReady:Boolean @2:10", "Parameter timeout:int @2:23", "Parameter retry:Boolean? @2:39",
    ],
  )
}

///|
test "by-reference, variadic and defaulted parameters are collected" {
  assert_eq(
    scan_summary("function f(array &$items = [1, 2], string ...$rest) {}"),
    [
      "Function f @2:10", "Parameter items:array @2:20", "Parameter rest:string @2:47",
    ],
  )
}

///|
test "untyped parameters have no annotation" {
  assert_eq(scan_summary("function f($value, $other = 1) {}"), [
    "Function f @2:10", "Parameter value @2:13", "Parameter other @2:21",
  ])
}

///|
test "promoted constructor parameters and attributes are handled" {
  let source =
    #|class P {
    #|  public function __construct(private readonly int $x, protected ?string $y = null) {}
    #|}
  assert_eq(scan_summary(source), [
    "Class P @2:7", "Function __construct @3:19", "Parameter x:int @3:53", "Parameter y:?string @3:75",
  ])
  assert_eq(scan_summary("function g(#[Sensitive] string $secret) {}"), [
    "Function g @2:10", "Parameter secret:string @2:33",
  ])
}

///|
test "properties and constants directly in a class body are collected" {
  let source =
    #|class A {
    #|  public int $count = 0;
    #|  private ?string $name;
    #|  public static bool $flag;
    #|  var $legacy;
    #|  const MAX = 10, MIN = 1;
    #|  public const int LIMIT = 5;
    #|}
  assert_eq(scan_summary(source), [
    "Class A @2:7", "Variable count:int @3:15", "Variable name:?string @4:20", "Variable flag:Boolean @5:23",
    "Variable legacy @6:8", "Constant MAX @7:9", "Constant MIN @7:19", "Constant LIMIT @8:20",
  ])
}

///|
test "local variables inside methods are not declarations" {
  let source =
    #|class A {
    #|  function run() {
    #|    $local = 1;
    #|  }
    #|}
  assert_eq(scan_summary(source), ["Class A @2:7", "Function run @3:12"])
}

///|
test "enum cases are collected but switch cases are not" {
  let source =
    #|enum Suit: string {
    #|  case Hearts = 'H';
    #|  case Spades;
    #|  public function label(): string { switch ($this) { case 1: return 'x'; } }
    #|}
  assert_eq(scan_summary(source), [
    "Enum Suit @2:6", "EnumCase Hearts @3:8", "EnumCase Spades @4:8", "Function label:string @5:19",
  ])
}

///|
test "use function and use const imports are not declarations" {
  assert_eq(scan_summary("use function Foo\\bar;\nuse const Foo\\BAZ;"), [])
}

///|
test "closure and arrow function parameters are collected without names" {
  let source =
    #|$f = function (int $a) use ($b): int { return $a; };
    #|$g = fn(int $x): int => $x * 2;
  assert_eq(scan_summary(source), [
    "Parameter a:int @2:21", "Parameter x:int @3:14",
  ])
}

///|
test "anonymous classes, class references and enum-named variables add no names" {
  let source =
    #|$x = new class extends Base { public int $v; };
    #|$n = Foo::class;
    #|$enum = 1;
  assert_eq(scan_summary(source), ["Variable v:int @2:43"])
}

///|
test "comments, strings, heredocs and attributes never produce declarations" {
  let source =
    #|// function hidden() {}
    #|# class Hidden {}
    #|/* interface H {} */
    #|$a = "class InString {$x}";
    #|$b = 'trait T';
    #|$c = <<<EOT
    #|class InHeredoc
    #|EOT;
    #|$d = <<<'RAW'
    #|class InNowdoc
    #|RAW;
    #|class Real {}
    #|#[Attribute] class Marked {}
  assert_eq(scan_summary(source), ["Class Real @13:7", "Class Marked @14:20"])
}

///|
test "inline HTML outside PHP tags is ignored" {
  let source = "<p>class Fake {}</p>\n<?php class Real {} ?>\n<b>interface Fake2</b>\n<?php interface Last {}"
  assert_eq(
    @php.scan(source).map(fn(d) { d.name().raw() + "@" + d.line().to_string() }),
    ["Real@2", "Last@4"],
  )
}

///|
test "truncated declarations are tolerated" {
  assert_eq(scan_summary("function"), [])
  assert_eq(scan_summary("function ("), [])
  assert_eq(scan_summary("class"), [])
  assert_eq(scan_summary("const"), [])
  assert_eq(scan_summary("enum E { case"), ["Enum E @2:6"])
  assert_eq(scan_summary("class A { public int $"), ["Class A @2:7"])
  assert_eq(scan_summary("$"), [])
}

///|
test "by-reference functions, grouped constants and enum conformances are handled" {
  let source =
    #|function &getItems(): array {}
    #|class K { const LIST = [1, 2], OTHER = 2; }
    #|enum E implements I {}
  assert_eq(scan_summary(source), [
    "Function getItems:array @2:11", "Class K @3:7", "Constant LIST @3:17", "Constant OTHER @3:32",
    "Enum E @4:6",
  ])
}

///|
test "indented heredoc terminators and echo tags are understood" {
  let source = "<?= $a ?>\n<?php\n$c = <<< EOT\n  class Inside\n  EOT;\nclass After {}"
  assert_eq(
    @php.scan(source).map(fn(d) { d.name().raw() + "@" + d.line().to_string() }),
    ["After@6"],
  )
}

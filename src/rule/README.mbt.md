# rule

Rule abstraction and diagnostics.

| Item | Description |
| :--- | :--- |
| `Rule` | Open trait: `id()`, `check(declaration)` for per-declaration rules, `check_all(declarations)` for rules that compare declarations |
| `Configured::new(rule, severity)` | A rule paired with its project severity |
| `Severity` | `Error`, `Warn`, `Off`; `Off` rules are never run |
| `Diagnostic` | `rule_id()`, `severity()`, `message()`, `name()`, `file()`, `line()`, `column()` |
| `run(declarations, configured)` | Applies every enabled rule to every declaration |
| `SingleLetterName::new(allowed?, test_parameters?)` | Reports one-letter names except those in `allowed`; `_` is never reported, and `test_parameters=false` skips parameters in test code |
| `sort_by_position(diagnostics)` | Orders diagnostics by file, line and column; `run` already returns this order |

## Built-in rules

| Rule id | Type | Reports |
| :--- | :--- | :--- |
| `single-letter-name` | `SingleLetterName` | One-letter names (`allowed` list; `_` is never reported; `test_parameters=false` skips parameters in test code) |
| `abbreviation` | `Abbreviation` | Dictionary abbreviations such as `msg` (`extra` entries extend the dictionary, `allowed` words are never reported) |
| `type-metadata` | `TypeMetadata` | Variables and parameters ending in a type word such as `userList`; SCREAMING_SNAKE_CASE constants are exempt |
| `interface-suffix` | `InterfaceSuffix` | Interfaces named `FooInterface` or `IFoo`, and protocols named `FooProtocol` |
| `boolean-prefix` | `BooleanPrefix` | Boolean variables and parameters without `is` / `has` / `can` ... (`extra` adds prefixes, `parameters=false` skips parameters, `test_parameters=false` skips parameters in test code) |
| `negated-boolean` | `NegatedBoolean` | Boolean names containing `not`, `invalid`, `disable` ... |
| `acronym-case` | `AcronymCase` | Acronyms written `XML` in some declarations and `Xml` in others (`extra` adds acronyms) |
| `synonym` | `Synonym` | Alias words of a `SynonymGroup` (optionally limited to kinds and to the first word); names the canonical word |

Boolean rules use explicit `Boolean` type annotations only. Functions returning Boolean are exempt from the prefix rule because verbs such as `contains` are valid method names.

## Examples

Run a chosen set of rules over declarations:

```mbt check
///|
test {
  let declarations = [
    @declaration.Declaration::new("x", Variable, 1, 5),
    @declaration.Declaration::new(
      "visible",
      Variable,
      2,
      5,
      type_annotation="Boolean",
    ),
  ]
  let diagnostics = @rule.run(declarations, [
    @rule.Configured::new(@rule.SingleLetterName::new(), Error),
    @rule.Configured::new(@rule.BooleanPrefix::new(), Warn),
  ])
  assert_eq(diagnostics.map(fn(d) { d.rule_id() }), [
    "single-letter-name", "boolean-prefix",
  ])
  assert_eq(diagnostics.map(fn(d) { d.name() }), ["x", "visible"])
  assert_true(diagnostics[0].severity() == Error)
}
```

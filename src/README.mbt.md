# namelint-mbt

[![CI](https://github.com/connect0459/namelint-mbt/actions/workflows/ci.yml/badge.svg)](https://github.com/connect0459/namelint-mbt/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](https://github.com/connect0459/namelint-mbt/blob/main/LICENSE)

A naming linter for Kotlin, Swift, and PHP source code, written in MoonBit. Its rules come from the four principles of [Naming Things](https://www.namingthings.co/): understandability, conciseness, consistency, and distinguishability.

## Status

Pre-release. Eight rules run over Kotlin, Swift, and PHP through a command-line tool and a library. Progress and design decisions are tracked in `docs/todo.md`.

## Approach

- Identifiers are collected by a tokenizer and a declaration scanner per language, not by a full parser. Rules that need types only look at explicit type annotations.
- Consistency is the highest-priority principle but cannot be judged from one identifier, so a project vocabulary (synonyms, allowed terms) is a first-class input, and consistency rules compare every file of a run.
- Every rule has a configurable severity (`error`, `warn`, or `off`), globally or per language, so that projects can adopt the linter gradually.
- Test code gets a relaxed rule set for parameter names that frameworks and test idioms dictate.

## Rules

| Rule | Reports |
| :--- | :--- |
| `single-letter-name` | One-letter names |
| `abbreviation` | Abbreviations such as `msg` (a small built-in dictionary; widely known ones like `url` and `id` are not in it) |
| `type-metadata` | Variables and parameters ending in a type word, such as `userList` or `nameString` |
| `interface-suffix` | `FooInterface` / `IFoo` interfaces and `FooProtocol` protocols (off for PHP, where the suffix is the convention) |
| `boolean-prefix` | Boolean variables without an `is` / `has` / `can` style prefix |
| `negated-boolean` | Boolean names containing `not`, `invalid`, `disable`, … |
| `acronym-case` | An acronym written `XML` in some names and `Xml` in others |
| `synonym` | Words that the vocabulary maps to a canonical word, such as `remove` → `delete` |

## Packages

| Package | Description |
| :--- | :--- |
| `connect0459/namelint/identifier` | `Identifier`: word splitting and naming convention detection |
| `connect0459/namelint/declaration` | `Declaration` and `Kind`: what a scanner finds |
| `connect0459/namelint/scanning` | Shared lexer and cursor used by the scanners |
| `connect0459/namelint/kotlin` / `swift` / `php` | `scan`: declaration scanners per language |
| `connect0459/namelint/rule` | `Rule` trait, `Diagnostic`, `Severity`, and the built-in rules |
| `connect0459/namelint/vocabulary` | `Vocabulary`: the project vocabulary, parsed from JSON |
| `connect0459/namelint/config` | `Config`: the `namelint.json` configuration, parsed from JSON |
| `connect0459/namelint/gitignore` | `Rules`: a matcher for one `.gitignore` file, following git's pattern rules |
| `connect0459/namelint/lint` | `lint_kotlin` / `lint_swift` / `lint_php` / `lint_sources`, `default_rules`, `Severities` |

## Installation

Build the command-line tool (native target; a release build is much faster on large trees):

```sh
moon build --release --target native
./_build/native/release/build/cmd/namelint/namelint.exe --help
```

To use the library, add it to your module and import the packages you need in your `moon.pkg`:

```sh
moon add connect0459/namelint
```

```mbt nocheck
///|
import {
  "connect0459/namelint/lint", // lint_kotlin, lint_swift, lint_php, lint_sources
  "connect0459/namelint/rule", // Diagnostic, Severity, Rule, …
  "connect0459/namelint/vocabulary", // Vocabulary
}
```

## Usage

### Command line

Pass files or directories. Directories are searched recursively for `.kt`, `.swift`, and `.php` files; hidden directories, `vendor`, `build`, `Pods`, `node_modules`, `DerivedData`, and anything matched by a `.gitignore`, the global git ignore file, or `.git/info/exclude` are skipped (explicitly named files are always read).

```sh
namelint src
```

```text
src/Account.kt:2:7: warn [acronym-case] Acronym casing is inconsistent: `XML` here, but `Xml` is used elsewhere
src/Account.kt:4:5: warn [synonym] `remove` is not the project's word for this concept; use `delete`
src/Account.kt:4:16: error [abbreviation] Abbreviation `msg` should be spelled out as `message`
src/Account.kt:4:29: warn [boolean-prefix] Boolean name should start with one of is, has, can, should, was, will, does, did, are, have
Found 4 diagnostics (1 errors, 3 warnings)
```

| Option | Meaning |
| :--- | :--- |
| `--config <file>` | Configuration file (default: `./namelint.json` if it exists) |
| `--format <text\|json>` | Output format; `json` prints one document with `diagnostics`, `summary`, and `errors` |
| `--vocabulary <file>` | Vocabulary file; replaces the configured vocabulary |
| `--exclude <name>` | Skip directories with this name (repeatable) |
| `--no-gitignore` | Do not skip files matched by any git ignore file |
| `--no-global-gitignore` | Ignore only the global git ignore file and `.git/info/exclude`; use it in CI so results do not depend on a developer's machine |
| `-v`, `--verbose` | List the ignore files that were read (`ignore_files` in JSON) |

The exit code is `1` when an `error` diagnostic is reported, `2` for a usage error or an unreadable path, and `0` otherwise. Every rule is a `warn` by default, so a plain run exits `0` until you raise a severity.

### Configuration

`namelint.json` in the working directory (or `--config`) sets severities per rule, with per-language overrides, plus excludes, the default format, and a vocabulary given inline or as a path relative to the file:

```json
{
  "format": "text",
  "exclude": ["generated"],
  "gitignore": true,
  "globalGitignore": true,
  "tests": ["**/spec/**", "!legacy/tests/**"],
  "rules": { "abbreviation": "error", "interface-suffix": "off" },
  "languages": { "swift": { "rules": { "interface-suffix": "warn" } } },
  "vocabulary": "vocabulary.json"
}
```

`tests` lists `.gitignore`-style patterns, relative to the configuration file, that add to the built-in test-code rules (directories named `test`, `tests`, `Tests`, `androidTest` or ending in `Tests`, files ending in `Test` or `Tests`); a `!` pattern removes code from them. In test code, parameters are not checked by `boolean-prefix` and `single-letter-name`.

Unknown keys, rule ids, and languages are errors, so a typo cannot silently disable a rule.

### Vocabulary

The vocabulary records what the team has agreed on. All sections are optional:

```json
{
  "synonyms": [
    { "canonical": "delete", "aliases": ["remove", "erase"] },
    { "canonical": "show", "aliases": ["display"], "kinds": ["function"], "position": "first" }
  ],
  "allowed_abbreviations": ["msg"],
  "abbreviations": { "ap": "accountsPayable" },
  "acronyms": ["kyc"],
  "allowed_names": ["sdkInt"],
  "boolean_prefixes": ["use", "enable"]
}
```

A synonym group can be limited to declaration kinds (`function`, `type`, `variable`, `parameter`, `constant`) and to the leading word of a name, so that a verb alias does not hit nouns such as `displayOrder`. `allowed_names` exempts whole identifiers (exact match) from every rule, which is the escape hatch for platform terms and legacy names.

### Library

`lint_kotlin`, `lint_swift`, and `lint_php` lint one source text. Each takes an optional vocabulary and severities and returns diagnostics ordered by position:

```mbt check
///|
test {
  let source = "class XmlParser\nclass XMLWriter\nfun removeUser(msg: String) {}"
  let json =
    #|{"synonyms": [{"canonical": "delete", "aliases": ["remove"]}]}
  let vocabulary = @vocabulary.Vocabulary::parse(json)
  let diagnostics = @lint.lint_kotlin(source, vocabulary~)
  let found = diagnostics.map(fn(d) {
    "\{d.line()}:\{d.column()} \{d.rule_id()}"
  })
  assert_eq(found, ["2:7 acronym-case", "3:5 synonym", "3:16 abbreviation"])
}
```

To lint a whole project, give `lint_sources` a list of `Source`s. Sources of one language are checked together, so `acronym-case` sees every file, and each diagnostic names its file:

```mbt check
///|
test {
  let sources = [
    @lint.Source::new("a.kt", Kotlin, "class XmlParser"),
    @lint.Source::new("b.kt", Kotlin, "class XMLWriter"),
  ]
  let diagnostics = @lint.lint_sources(sources)
  assert_eq(diagnostics.map(fn(d) { d.file() }), ["b.kt"])
}
```

Severities are set with `@lint.Severities::new(global=…, by_language=…)`; to use your own rules, implement the `Rule` trait and pass `rules=[…]`.

## Examples and templates

- [`examples/`](https://github.com/connect0459/namelint-mbt/tree/main/examples) holds runnable projects for Kotlin, Swift, and PHP, each with deliberately imperfect names, a `namelint.json`, a `vocabulary.json`, and the real output. The tests run them, so they cannot drift from the tool.
- [`templates/`](https://github.com/connect0459/namelint-mbt/tree/main/templates) holds a `namelint.json` and a `vocabulary.json` that list every key with its default, to copy into a project.

## Limitations

- Identifiers come from scanners, not parsers: closure parameters, `for` / `catch` bindings, and PHP local variables are not collected.
- Type-aware rules (`boolean-prefix`, `negated-boolean`) only see explicit type annotations.
- Git ignore handling covers the `.gitignore` files from the repository root down to the scanned path and those found while walking, plus the global ignore file at its default location and `.git/info/exclude`; `core.excludesFile` in `~/.gitconfig` is not interpreted.

## Documentation

Each public package has a `README.mbt.md` with an overview of its key types and an API reference.

## Contributing

See [CONTRIBUTING.md](https://github.com/connect0459/namelint-mbt/blob/main/CONTRIBUTING.md).

## License

[Apache-2.0](https://github.com/connect0459/namelint-mbt/blob/main/LICENSE)

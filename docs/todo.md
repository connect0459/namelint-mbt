# todo - namelint

Current state: **Phases 1–5 done**: eight rules (seven tier A, one tier C) over Kotlin, Swift, and PHP scanners, tunable by a project vocabulary (`identifier`, `declaration`, `scanning`, `kotlin`, `swift`, `php`, `vocabulary`, `rule`, `lint` packages). A `namelint` command with a configuration file (rule severities, per-language overrides, excludes, vocabulary, format) exists.

---

## Decisions

- **Scope**: lint identifier names in Kotlin, Swift, and PHP repositories against the principles of "Naming Things" (understandability, conciseness, consistency, distinguishability). Source of rules: `essences/naming-things.md` and the book.
- **Implementation language**: MoonBit.
- **No tree-sitter**: identifiers are collected by a tokenizer plus a declaration scanner per language. Full parsing is out of scope. Rules that need type inference are limited to declarations that carry explicit type annotations.
- **Rule tiers**: A = lexical (identifier and kind only), B = needs types, C = needs a project vocabulary, D = human judgement (not linted).
- **Priority**: consistency is the highest-priority principle but needs the vocabulary file (tier C), so the vocabulary is a first-class input, not an afterthought.
- **False positives**: every rule has a severity (`error` / `warn` / `off`) configurable per project.
- **First vertical slice**: Kotlin.
- **Naming**: module `connect0459/namelint`, repository `namelint-mbt`.
- **Package layout**: one sub-package per feature under `src/` (Package by Features); the root package stays empty.
- **Identifier**: `Identifier::new` is total (no exceptions, empty name has no words). Digit runs are independent words (`user2fa` → `user`, `2`, `fa`). Original casing is kept; lowercasing is a separate method.
- **Convention**: `Lowercase`, `Uppercase`, `Camel`, `Pascal`, `Snake`, `ScreamingSnake`, `Mixed`. A single-case word is not forced into camel or snake.
- **Coverage goal**: 100% line coverage for every package so far.
- **Encapsulation**: struct fields are `priv` with name-only accessors; objects that callers build are created through `new` functions.
- **Scanner scope (Phase 2)**: `val` / `var` / `fun` / `class` / `object` / `interface` and function / primary-constructor parameters, with explicit type annotations kept for tier B rules. Lambda parameters, `for` / `catch` variables and type parameters are not scanned.
- **Rule API**: `Rule` trait (`id`, `check` returning a message) plus `Configured` (rule + `Error` / `Warn` / `Off`); `Off` rules are skipped. `Diagnostic` carries rule id, severity, message, name, line, column.
- **single-letter-name**: every scanned kind is checked; `_` is not a name. The `allowed` list is configurable and empty by default, because loop variables and the implicit `it` are not scanned.
- **Phase 2 scope**: library only. CLI and configuration file are deferred.
- **Rule trait**: open (`pub(open)`) so callers can add rules. `check_all` sees every declaration handed to `lint`, which lets consistency rules compare declarations; it defaults to applying `check` one by one.
- **abbreviation**: built-in dictionary of abbreviation → full word, extendable per rule instance. Widely known abbreviations (`url`, `id`, `http`) are simply absent from it.
- **type-metadata**: variables and parameters of two or more words whose last word is a type word (`String`, `List`, `Map`, ...). Functions and classes are exempt.
- **interface-suffix**: interfaces with an `Interface` suffix or an `I` prefix followed by a capital and a lowercase letter (`IParser`, but not `IOStream`).
- **boolean-prefix / negated-boolean**: only declarations with an explicit `Boolean` annotation. Prefixes: is, has, can, should, was, will, does, did, are, have. Functions are exempt from the prefix rule (verbs such as `contains` are valid) but not from the negation rule.
- **acronym-case**: compares all declarations passed together (file today, project once a CLI exists). The majority casing is the reference; a tie favours the first occurrence. Only camelCase and PascalCase names count, and a lowercase leading word of a camelCase name carries no style. Default rule id is `acronym-case`.
- **Default severity**: every built-in rule is `Warn`.
- **Kind**: extended with `Struct`, `Enum`, `EnumCase`, `Protocol`, `Trait`, `Constant`, `TypeAlias`. Swift `actor` maps to `Class`. The Kotlin scanner still reports `enum class` as `Class` and `const val` as `Variable`.
- **Shared scanning code**: `scanning` holds `Token`, `Lexer` (position tracking, comment and string skipping) and `Cursor` (type annotation reading, bracket skipping, recording). Language packages only supply a tokenizer loop and declaration grammar.
- **Type annotation normalization**: `Cursor::record` maps `Bool`, `bool`, `Bool?`, `?bool`, `bool|null` to `Boolean` / `Boolean?`, so rules stay language independent. Words in an annotation keep a space between them (`some View`).
- **Swift scope**: `let` / `var` (tuple and optional bindings), `func` (internal parameter name), `init`, `class` / `actor` / `struct` / `enum` / `protocol`, enum cases, `typealias`. Skipped: closure parameters, `for` / `catch` bindings, `associatedtype`, `subscript`, operator functions.
- **PHP scope**: `class` / `interface` / `trait` / `enum` and cases, functions, methods, closures and arrow functions with typed parameters, properties directly in a class body, `const`. Names omit `$`. Local variables are not scanned because PHP has no declaration keyword for them.
- **Vocabulary format**: a JSON string parsed by `Vocabulary::parse` (core `json`), so the package stays pure and reading the file is the caller's job. Sections, all optional: `synonyms` (canonical + aliases), `allowed_abbreviations`, `abbreviations` (abbreviation → spelled-out form), `acronyms`. Words are lowercased, unknown keys and a word in two synonym groups are errors.
- **synonym**: aliases are matched as whole lowercase words and reported with the canonical word. No stemming, so `removed` is not an alias of `remove`.
- **Vocabulary hooks**: `allowed_abbreviations` silences `abbreviation` (and wins over `abbreviations`), `abbreviations` extends its dictionary, `acronyms` extends `acronym-case`.
- **Multi-file input**: `Declaration` and `Diagnostic` carry a file path. `lint_sources` checks the sources of one language together (consistency is never compared between languages) and applies each language's default rules unless `rules` is given. File reading stays with the future CLI.
- **CLI layout** (modelled on starlark-mbt): the executable is `src/cmd/namelint` (`pkgtype(kind: "executable")`, arguments and stdout only); everything testable lives in `src/internal/cli` (`parse_args`, `collect_sources`, `format_text`, `format_json`, `exit_code`, `run_to` with an output callback). File access uses `moonbitlang/x/fs` (`moonbitlang/x@0.5.9`), which works on all four backends, so the `internal/cli` tests run on every target.
- **CLI interface**: `namelint [--format text|json] [--vocabulary FILE] [--exclude NAME]... <path>...`; both `--opt=value` and `--opt value` are accepted, `--` ends options, `-h` / `--help` prints usage. Language comes from the extension (`.kt`, `.swift`, `.php`). All sources of one run go through `lint_sources`, so consistency rules see the whole run.
- **CLI exit codes**: 1 if any diagnostic has `Error` severity, 2 for a usage error, an unreadable vocabulary, or an unreadable path (when no error diagnostics exist), else 0. Because every default rule is `Warn`, a plain run exits 0 until severity is configurable.
- **CLI output**: text is one `file:line:col: severity [rule] message` line per diagnostic plus a summary; JSON is a single document with `diagnostics`, `summary` and `errors` (unreadable paths), so stdout stays machine-readable. Diagnostics are ordered by file, line and column; equal positions keep rule order.
- **CLI directory walk**: names within a directory are sorted; hidden names and `vendor`, `build`, `Pods`, `node_modules`, `DerivedData` are skipped, `--exclude` adds more. A path named explicitly is always read, even inside an excluded directory. An unreadable path is reported and does not stop the run.
- **CLI coverage exception**: `src/cmd/namelint/main.mbt` (argument wiring), the two `IOError` branches for directory and file reads, and the dangling-symlink skip cannot be exercised without permission-denied or symlink fixtures and stay uncovered.
- **Dangling symbolic links** found while walking a directory are skipped silently, because they were not asked for and would otherwise flip the exit code to 2; an unreadable path named on the command line is still reported.
- **Tuning after a trial on real Kotlin code**: `type-metadata` exempts SCREAMING_SNAKE_CASE names (decided by the name's convention, not the declaration kind, because Kotlin `const val` is a `Variable`). The abbreviation dictionary drops `res` (ambiguous) and `dir`, `env`, `doc`, `len`, `pos`, `src` (widely known); a team can add them back through `abbreviations`.
- **Vocabulary additions**: `allowed_names` (exact, case-sensitive identifiers that no rule reports; filtered after the rules run so they still count when `acronym-case` judges consistency) and `boolean_prefixes` (extra accepted prefixes such as `use`; the built-in list is unchanged because Naming Things recommends predicate prefixes).
- **Swift Boolean parameters**: `BooleanPrefix` has a `parameters` switch, and `default_rules(Swift)` turns it off. Parameter names are often dictated by framework signatures (for example `animated`) and the scanner does not track `override`; Boolean variables and properties are still checked.
- **Swift `Protocol` suffix stays a warning by default**: the Swift API Design Guidelines reserve such a suffix for rare exceptions, so the rule is not relaxed for Swift. Teams that use it as a house convention silence it through `allowed_names`. Severity can already be `Warn` or `Off` per rule through `Configured`, but the CLI cannot set it until the configuration file exists.
- **Test code**: `Source::new` decides from the path whether a source is test code (`is_test_path`): a directory named `test`, `tests`, `Test`, `Tests`, `androidTest` or ending in `Tests`, or a file name ending in `Test` / `Tests`. Directories ending in plain `Test` do not count because names such as `AbTest` are product features. The flag travels on `Declaration` (`with_test` / `in_test`).
- **Relaxed rules in test code**: `default_rules` builds `SingleLetterName` and `BooleanPrefix` with `test_parameters=false`, so parameters in test code are skipped by `single-letter-name` and `boolean-prefix` (data-provider flags such as `expected`, sort callbacks such as `a` / `b`). `abbreviation` and every other rule apply to tests unchanged, on purpose, so test names keep being improved. `type-metadata` is not relaxed.
- **Configuration file** (`namelint.json`, package `config`, JSON like the vocabulary): keys `format`, `exclude`, `vocabulary` (a path, resolved against the configuration file's directory, or the vocabulary object inline), `rules` (rule id → `error` / `warn` / `off`) and `languages.<kotlin|swift|php>.rules` (beats the global `rules` for that language). Unknown keys, rule ids and languages are errors so a typo cannot silently disable a rule. Severity resolution order: language entry, global entry, rule default.
- **Configuration discovery**: `--config FILE`, otherwise `./namelint.json` if it exists; there is no upward search because the tool is meant to run from the repository root. Command-line `--format` and `--vocabulary` replace the configured values, `--exclude` adds to the configured ones, and a broken configuration is a usage error (exit code 2).
- **Rules are never omitted from a rule set, only switched off**: `interface-suffix` is part of the PHP rule set with default severity `Off`, so a configuration can enable it. `lint.rule_ids()` lists the ids a configuration may name. Granularity beyond language (per path) is deliberately not offered yet.
- **Narrowed synonym groups**: a group may carry `kinds` (coarse categories: `function`, `type` = class / object / interface / struct / enum / protocol / trait / type alias, `variable`, `parameter`, `constant` = constant / enum case) and `position` (`first` = only the leading word of a name, `any` = anywhere, the default). Omitting both keeps the earlier behaviour. On real code this turned 138 hits of a verb alias on noun uses into a handful. Unknown keys inside a synonym group are now errors. `first`/`last`/`any` was considered and left out until a trailing-word case appears.
- **`.gitignore` handling** (package `gitignore`, pure matcher; the walk in `internal/cli` combines files): on by default, `--no-gitignore` or `\"gitignore\": false` turns it off. The `.gitignore` files read are those from the repository root (the nearest ancestor of the scanned path that contains `.git`, directory or file) down to the scanned path, plus the ones met while walking; without a repository only the scanned path and below count. `.git/info/exclude` and the global ignore file are not read because they are per user and would make results irreproducible. The deepest file with an opinion decides, the last matching pattern within a file wins, and an ignored directory is never entered (so a child cannot be re-included, as in git). The syntax covers `*`, `?`, `[...]`, `**`, anchoring, directory-only patterns, `!`, escapes, comments and CRLF. It combines with the default excludes and `--exclude` as a union, and files named explicitly are always read.
- **Performance of the walk**: a first version made a two-hundred-thousand-file tree twelve times slower, because every entry was judged against every pattern. Entries that are neither directories nor files of a known language are now skipped before any gitignore lookup, kinds are stat'ed once, and the matcher rejects impossible segments (too short, wrong first character) before backtracking; the cost is now about a fifth over a walk without gitignore.
- **String ordering**: `String` comparison in MoonBit is shortlex (length first). Anything user-visible that sorts text must use `lexical_compare`; the directory walk and the file order of diagnostics did not before and do now.
- **Configurable test paths**: the `tests` key lists `.gitignore`-style patterns (the existing matcher is reused) that are added to the built-in test-code rules; a `!` pattern removes paths from them. Patterns are relative to the configuration file's directory, so the result does not depend on where the tool is run; sources outside that directory, and runs without a configuration file, use the built-in rules only. A path is classified by its own name and every ancestor directory, and the deepest level with an opinion wins (`spec/` then `!spec/helpers/` makes `spec/helpers/a.kt` production code), which differs from git where a child of an excluded directory cannot be re-included. There is no command-line flag for it. `Source::with_test` lets a caller override the decision.
- **Language rule sets**: `default_rules(language)`; PHP omits `interface-suffix` because the `Interface` suffix is the PHP convention (following the language's conventions outranks the rule). Swift protocols are checked for a `Protocol` suffix by the same rule.

---

## Phases

Each phase follows Red → Green → Refactor.

- [x] **Phase 1 — Word splitting**: `Identifier` value object, camel / snake / acronym splitting
- [x] **Phase 2 — First rule end to end**: single-letter names, with a minimal Kotlin scanner
- [x] **Phase 3 — Tier A rules**: abbreviations, type metadata, boolean naming, acronym case mix, `Interface` suffix
- [x] **Phase 4 — Swift and PHP scanners**
- [x] **Phase 5 — Vocabulary (tier C)**: synonym groups, allowed abbreviations

---

## Open

- Language conventions beyond `interface-suffix` (for example PHP `snake_case` versus `camelCase` names) are not modelled yet.
- Rules do not yet see scope (for example a method name that repeats its enclosing class).
- `.git/info/exclude` and the global ignore file are not read.
- Trial runs: Kotlin, Swift and PHP done once (results are kept out of the repository). A PHP codebase of over twenty thousand files ran to completion in about five seconds with a release build (about a minute with a debug build), and every sampled position in the Swift and PHP runs matched the source. Prefer `moon build --release` for large trees.
- Property names with a leading underscore and a list or map suffix are the bulk of `type-metadata` hits on PHP; they are legitimate findings but repetitive, so output grouping by name may help.
- `synonym` still has no notion of part of speech or of compound concepts; narrowing is manual (see the decision below), and vocabularies must be curated by the team because candidates derived from word counts were mostly noise.
- `interface-suffix` reports the `I` prefix that some Kotlin projects keep during migration; today the only escape is `allowed_names`.
- Coverage goal for later packages (scanner, rules) to be agreed before implementation.
- Targets: resolved. The `namelint` executable is built per target with the rest, and the packages (including `internal/cli`) pass the tests on all four backends.

# todo - namelint

Current state: **Phases 1–3 done** (`identifier`, `declaration`, `kotlin`, `rule`, `lint` packages); seven tier A rules implemented for Kotlin.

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

---

## Phases

Each phase follows Red → Green → Refactor.

- [x] **Phase 1 — Word splitting**: `Identifier` value object, camel / snake / acronym splitting
- [x] **Phase 2 — First rule end to end**: single-letter names, with a minimal Kotlin scanner
- [x] **Phase 3 — Tier A rules**: abbreviations, type metadata, boolean naming, acronym case mix, `Interface` suffix
- [ ] **Phase 4 — Swift and PHP scanners**
- [ ] **Phase 5 — Vocabulary (tier C)**: synonym groups, allowed abbreviations

---

## Open

- Diagnostics are grouped by rule, not sorted by position; sort when the CLI prints them.
- Rules do not yet see scope: a name that repeats an enclosing class or a project-wide vocabulary is Phase 5 material.
- Coverage goal for later packages (scanner, rules) to be agreed before implementation.
- Targets: native only for the CLI, pure packages on all backends?

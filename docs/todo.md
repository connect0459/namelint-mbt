# todo - namelint

Current state: **scaffold only** (no rules implemented yet).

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

---

## Phases

Each phase follows Red → Green → Refactor.

- [ ] **Phase 1 — Word splitting**: `Identifier` value object, camel / snake / acronym splitting
- [ ] **Phase 2 — First rule end to end**: single-letter names, with a minimal Kotlin scanner
- [ ] **Phase 3 — Tier A rules**: abbreviations, type metadata, boolean naming, acronym case mix, `Interface` suffix
- [ ] **Phase 4 — Swift and PHP scanners**
- [ ] **Phase 5 — Vocabulary (tier C)**: synonym groups, allowed abbreviations

---

## Open

- Coverage goal (to be agreed before implementation).
- Targets: native only for the CLI, pure packages on all backends?

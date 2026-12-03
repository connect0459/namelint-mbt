# namelint-mbt

[![CI](https://github.com/connect0459/namelint-mbt/actions/workflows/ci.yml/badge.svg)](https://github.com/connect0459/namelint-mbt/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](https://github.com/connect0459/namelint-mbt/blob/main/LICENSE)

A naming linter for Kotlin, Swift, and PHP source code, written in MoonBit. Its rules come from the four principles of [Naming Things](https://www.namingthings.co/): understandability, conciseness, consistency, and distinguishability.

## Status

Pre-release. The module is scaffolded, but no rules are implemented yet. Progress is tracked in `docs/todo.md`.

## Approach

- Identifiers are collected by a tokenizer and a declaration scanner per language, not by a full parser.
- Rules that need only an identifier and its kind (single-letter names, abbreviations, type metadata in names, boolean prefixes) come first.
- Rules that need a shared vocabulary (synonyms for one concept) read a project vocabulary file, because consistency cannot be judged from a single identifier.
- Every rule has a configurable severity (`error`, `warn`, or `off`) so that projects can adopt the linter gradually.

## Development

See [CONTRIBUTING.md](CONTRIBUTING.md) for setup and the development workflow.

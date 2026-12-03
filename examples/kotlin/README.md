# Kotlin example

An order service whose names break most rules, with a configuration that tunes them. Every name in the sources is deliberately imperfect.

## Try it

From this directory (`namelint.json` is picked up automatically):

```sh
namelint src
```

```text
src/main/OrderService.kt:4:9: warn [type-metadata] Type name `List` at the end of the name is already known from the declared type
src/main/OrderService.kt:5:9: warn [boolean-prefix] Boolean name should start with one of is, has, can, should, was, will, does, did, are, have, use
src/main/OrderService.kt:6:9: warn [negated-boolean] Boolean name contains the negation `Not`; prefer a positive form
src/main/OrderService.kt:11:9: warn [synonym] `remove` is not the project's word for this concept; use `delete`
src/main/OrderService.kt:11:35: error [abbreviation] Abbreviation `msg` should be spelled out as `message`
src/main/OrderService.kt:13:9: warn [synonym] `display` is not the project's word for this concept; use `show`
src/main/OrderService.kt:15:15: warn [single-letter-name] Single-letter name `x` does not say what it represents
src/main/OrderService.kt:15:23: warn [single-letter-name] Single-letter name `y` does not say what it represents
src/main/OrderService.kt:18:11: warn [interface-suffix] Interface name should not carry an `Interface` suffix
src/main/OrderService.kt:22:7: warn [acronym-case] Acronym casing is inconsistent: `XML` here, but `Xml` is used elsewhere
src/test/OrderServiceTest.kt:6:26: error [abbreviation] Abbreviation `msg` should be spelled out as `message`
Found 11 diagnostics (2 errors, 9 warnings)
```

The exit code is `1` because an `error` diagnostic is reported. Delete `namelint.json` to see what the defaults report, then add the settings back one at a time.

## What the configuration shows

| Setting | Effect here |
| :--- | :--- |
| `exclude` | `src/generated` is skipped, so `val x` there is not reported |
| `tests` | `src/spec/` is test code through a pattern, so `expected: Boolean` there is not reported; `src/test/` is test code by the built-in rules, yet `msg` is still reported because `abbreviation` applies to tests |
| `rules` | `abbreviation` is raised to `error`, so the run exits with code 1 |
| `vocabulary` | `remove` → `delete` (any name), `display` → `show` (functions only, leading word only, so `displayOrder` is left alone), `sdkInt` is exempt, and `use` is an accepted Boolean prefix (`useCache`) |

## Files

| File | Role |
| :--- | :--- |
| `namelint.json` | Severities, excludes, test paths and the vocabulary location |
| `vocabulary.json` | The terms this fictional team has agreed on |

A copy-and-edit starting point lives in [`templates/`](../../templates).

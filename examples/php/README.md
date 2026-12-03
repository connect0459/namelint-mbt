# PHP example

An order repository with PHP-style declarations. Every name in the sources is deliberately imperfect.

## Try it

From this directory (`namelint.json` is picked up automatically):

```sh
namelint src tests
```

```text
src/OrderRepository.php:3:11: warn [interface-suffix] Interface name should not carry an `Interface` suffix
src/OrderRepository.php:9:20: warn [type-metadata] Type name `List` at the end of the name is already known from the declared type
src/OrderRepository.php:10:19: warn [boolean-prefix] Boolean name should start with one of is, has, can, should, was, will, does, did, are, have
src/OrderRepository.php:14:21: warn [synonym] `remove` is not the project's word for this concept; use `delete`
src/OrderRepository.php:14:53: warn [negated-boolean] Boolean name contains the negation `Not`; prefer a positive form
src/OrderRepository.php:18:33: warn [single-letter-name] Single-letter name `a` does not say what it represents
src/OrderRepository.php:18:41: warn [single-letter-name] Single-letter name `b` does not say what it represents
src/OrderRepository.php:28:7: warn [acronym-case] Acronym casing is inconsistent: `SQL` here, but `Sql` is used elsewhere
tests/OrderRepositoryTest.php:9:21: warn [abbreviation] Abbreviation `Tmp` should be spelled out as `temporary`
tests/OrderRepositoryTest.php:9:49: warn [abbreviation] Abbreviation `tmp` should be spelled out as `temporary`
Found 10 diagnostics (0 errors, 10 warnings)
```

The exit code is `0`: every diagnostic is a `warn`. Delete `namelint.json` to see what the defaults report, then add the settings back one at a time.

## What the configuration shows

| Setting | Effect here |
| :--- | :--- |
| `languages.php.rules` | `interface-suffix` is off for PHP by default (the `Interface` suffix is its convention); this configuration switches it on as a `warn` |
| `vocabulary` | `msg` is an allowed abbreviation, and `remove` → `delete` |
| Built-in behaviour | Names are reported without the `$`, a SCREAMING_SNAKE constant such as `MAX_RETRY_COUNT_INT` is exempt from `type-metadata`, and parameters in `tests/` are exempt from `boolean-prefix` and `single-letter-name` |

## Files

| File | Role |
| :--- | :--- |
| `namelint.json` | Severities, excludes, test paths and the vocabulary location |
| `vocabulary.json` | The terms this fictional team has agreed on |

A copy-and-edit starting point lives in [`templates/`](../../templates).

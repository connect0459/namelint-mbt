# Swift example

A catalog screen with inconsistent acronym casing. Every name in the sources is deliberately imperfect.

## Try it

From this directory (`namelint.json` is picked up automatically):

```sh
namelint Sources Tests
```

```text
Sources/Catalog/CatalogViewController.swift:1:10: warn [interface-suffix] Protocol name should not carry a `Protocol` suffix
Sources/Catalog/CatalogViewController.swift:5:9: error [acronym-case] Acronym casing is inconsistent: `URL` here, but `Url` is used elsewhere
Sources/Catalog/CatalogViewController.swift:7:9: error [acronym-case] Acronym casing is inconsistent: `Id` here, but `ID` is used elsewhere
Sources/Catalog/CatalogViewController.swift:9:9: warn [boolean-prefix] Boolean name should start with one of is, has, can, should, was, will, does, did, are, have, shows
Sources/Catalog/CatalogViewController.swift:11:9: warn [negated-boolean] Boolean name contains the negation `Not`; prefer a positive form
Sources/Catalog/CatalogViewController.swift:15:10: warn [synonym] `remove` is not the project's word for this concept; use `delete`
Sources/Catalog/CatalogViewController.swift:22:7: error [acronym-case] Acronym casing is inconsistent: `KYC` here, but `Kyc` is used elsewhere
Tests/CatalogTests/CatalogViewControllerTests.swift:4:10: warn [abbreviation] Abbreviation `Tmp` should be spelled out as `temporary`
Tests/CatalogTests/CatalogViewControllerTests.swift:4:26: warn [abbreviation] Abbreviation `tmp` should be spelled out as `temporary`
Found 9 diagnostics (3 errors, 6 warnings)
```

The exit code is `1` because an `error` diagnostic is reported. Delete `namelint.json` to see what the defaults report, then add the settings back one at a time.

## What the configuration shows

| Setting | Effect here |
| :--- | :--- |
| `rules` | `acronym-case` is an `error` for every language |
| `languages.swift.rules` | `type-metadata` is switched off for Swift only, so `itemList` is not reported |
| `vocabulary` | `kyc` joins the acronyms that must be cased consistently (`KYCForm` versus `KycReport`), `shows` is an accepted Boolean prefix (`showsBanner`), and `remove` → `delete` |
| Built-in behaviour | Swift parameters are not checked by `boolean-prefix`, so `show(animated: Bool)` is fine, and the `Protocol` suffix is still a warning |

## Files

| File | Role |
| :--- | :--- |
| `namelint.json` | Severities, excludes, test paths and the vocabulary location |
| `vocabulary.json` | The terms this fictional team has agreed on |

A copy-and-edit starting point lives in [`templates/`](../../templates).

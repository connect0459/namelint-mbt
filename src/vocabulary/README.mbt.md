# vocabulary

The project vocabulary: terms the team has agreed on. It is parsed from a JSON string; reading the file is the caller's job so the package runs on every backend.

```json
{
  "synonyms": [
    { "canonical": "delete", "aliases": ["remove", "erase"] },
    { "canonical": "show", "aliases": ["display"], "kinds": ["function"], "position": "first" }
  ],
  "allowed_abbreviations": ["msg"],
  "abbreviations": { "ap": "accountsPayable" },
  "acronyms": ["kyc"],
  "allowed_names": ["sdkInt", "IDependencies"],
  "boolean_prefixes": ["use", "enable"]
}
```

| Section | Meaning |
| :--- | :--- |
| `synonyms` | Each concept has one canonical word; aliases are reported and replaced by it. A group may add `kinds` (`function`, `type`, `variable`, `parameter`, `constant`) and `position` (`first` = only the leading word of a name, `any` = anywhere, the default) so that a verb alias does not hit nouns such as `displayOrder` |
| `allowed_abbreviations` | Abbreviations the `abbreviation` rule must accept in this project |
| `abbreviations` | Extra abbreviation → spelled-out form entries for the `abbreviation` rule |
| `acronyms` | Extra acronyms the `acronym-case` rule keeps consistent |
| `allowed_names` | Whole identifiers (exact, case-sensitive) that no rule reports; they still count when consistency is judged |
| `boolean_prefixes` | Extra prefixes the `boolean-prefix` rule accepts |

All sections are optional, words are lowercased (except `allowed_names`), unknown keys are errors, and a word may appear in only one synonym group. `Vocabulary::parse` raises `VocabularyError` with a message on invalid input.

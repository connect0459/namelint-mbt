# vocabulary

The project vocabulary: terms the team has agreed on. It is parsed from a JSON string; reading the file is the caller's job so the package runs on every backend.

```json
{
  "synonyms": [{ "canonical": "delete", "aliases": ["remove", "erase"] }],
  "allowed_abbreviations": ["msg"],
  "abbreviations": { "ap": "accountsPayable" },
  "acronyms": ["kyc"]
}
```

| Section | Meaning |
| :--- | :--- |
| `synonyms` | Each concept has one canonical word; aliases are reported and replaced by it |
| `allowed_abbreviations` | Abbreviations the `abbreviation` rule must accept in this project |
| `abbreviations` | Extra abbreviation → spelled-out form entries for the `abbreviation` rule |
| `acronyms` | Extra acronyms the `acronym-case` rule keeps consistent |

All sections are optional, words are lowercased, unknown keys are errors, and a word may appear in only one synonym group. `Vocabulary::parse` raises `VocabularyError` with a message on invalid input.

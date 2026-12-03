# Templates

Starting points to copy into a project. Both files list every key with its default, so you can delete what you do not need.

| File | Purpose |
| :--- | :--- |
| [`namelint.json`](namelint.json) | Output format, excluded directories, ignore-file handling, test-code patterns, rule severities (`error`, `warn`, `off`), per-language overrides, and the vocabulary location |
| [`vocabulary.json`](vocabulary.json) | Synonym groups, allowed and extra abbreviations, extra acronyms, exempt names, and extra Boolean prefixes |

Copy both next to your sources, then run `namelint <paths>` from that directory. See the [examples](../examples) for filled-in versions and the root README for what each key means.

Rule ids you can use in `rules`: `single-letter-name`, `abbreviation`, `type-metadata`, `interface-suffix`, `boolean-prefix`, `negated-boolean`, `acronym-case`, `synonym`. Language keys: `kotlin`, `swift`, `php`.

# Security Policy

## Supported Versions

Only the latest release on the `main` branch is actively maintained.
Older versions do not receive security fixes.

| Version  | Supported |
| :------- | :-------- |
| latest   | ✓         |
| < latest | ✗         |

## Reporting a Vulnerability

**Please do not open a public GitHub issue for security vulnerabilities.**

Use GitHub's [private vulnerability reporting][private-report] feature to disclose issues confidentially. You will receive an acknowledgment within **5 business days**, and a resolution timeline once the report is triaged.

[private-report]: https://github.com/connect0459/namelint-mbt/security/advisories/new

## Scope

The following vulnerability classes are in scope for this project:

- **Scanner crashes** — any source input (including malformed, truncated, or adversarially crafted Kotlin, Swift, or PHP) that causes a panic, SIGSEGV, or unhandled runtime error when scanning.
- **Resource exhaustion** — inputs that cause unbounded memory growth, CPU spin, or stack overflow (e.g. deeply nested constructs, pathological string or heredoc literals).
- **Unsafe file handling** — a configuration or vocabulary file that makes the linter read or write outside the paths it was asked to process.

The following are **out of scope**:

- Issues in third-party dependencies (report those upstream).
- Denial of service through resource limits that the embedding application intentionally leaves unset (configuring limits is the caller's responsibility).
- Theoretical issues without a reproducible proof-of-concept.

## Disclosure Policy

Once a fix is released, we will publish a GitHub Security Advisory with full details. The typical timeline from report to public disclosure is **30 days**, though we may extend it by mutual agreement when a fix requires significant changes.

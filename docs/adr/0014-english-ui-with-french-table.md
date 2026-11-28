# 0014. English UI source with a French table, and an English-only repository

- Status: Accepted
- Date: 2026-10-25

## Context

The app shipped with French UI text. It needed English and French, with a language setting.

## Decision

- UI strings are English and go through `tr(...)`; the French text is in `App/Strings.swift`, added in the same change. Shortcuts strings use `App/fr.lproj/Localizable.strings`. Settings > General has a language switch.
- Code, comments, commits, PR bodies and release notes are in English.
- `make check` compiles the French table and asserts a French entry for every history template and banner.
- Dates and numbers are formatted in the language of the text.

## Alternatives considered

Not recorded: the decision predates the available session transcripts.

## Consequences

Every visible string change touches `App/Strings.swift`; a missing French entry fails `make check` for the covered templates.

## Sources

- Commit b0fbe65; `.claude/rules/swift.md`, `.claude/rules/test.md`.
- Commits 5f26489, a764af0, bc05261, 100b7fb (PR #19).
- Session `de8ff412-be54-4dec-8875-c9fa11d27aca.jsonl` (2026-10-30): English/French version asked for the menu and settings changes.

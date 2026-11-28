# 0018. No comment explains code; exceptions and tracked debt use fixed one-line forms

- Status: Accepted
- Date: 2026-11-25

## Context

An audit of the repository found explanatory comments throughout `Shared/`, `Daemon/`, `App/`, `Tests/`, CI and `site/`. The user's position: a comment that explains code means the code does not explain itself. The existing `// ponytail:` lines described shortcuts with no follow-up.

## Decision

- No comment explains code: rename, extract a named constant (constants module), a function, a type or an enum, or add a test instead.
- One exception, for a fact the code cannot express (hardware quirk, private API, OS bug): `// exception: <fact> (<source URL>)`.
- A shortcut or a smell deeper than the task is not fixed in the same PR: it gets its own issue, a `// ponytail: <limit> (<issue URL>)` line where it lives, and one line in the PR body. A `ponytail:` line is tracked debt, removed by the PR that fixes its issue.
- Tests: one function per behaviour, named after it, no comment.

## Alternatives considered

Fixing every deeper smell inside the PR that found it: rejected by the user, a separate issue and PR is preferred.

## Consequences

- Cleanup PRs per area (#50, #51, #54, #55, #57, #60, #61) replaced comments with names, enums and constants, keeping wire keys ([0002](0002-socket-protocol-validated-and-compatible.md)).
- Each `ponytail:` line in the code links an open issue (on `dev` at the time of writing: #53, #56, #58, #59, #62 to #69).

## Sources

- `.claude/rules/swift.md`, `.claude/rules/test.md`; issue #36, PR #46 (commit e8f8910); PRs #50, #51, #54, #55, #57, #60, #61.
- Session `14c501bc-6dc3-4e47-9d36-64bf41fd5ecf.jsonl` (2026-11-25): audit request and the ponytail tracking rule discussed with the user.

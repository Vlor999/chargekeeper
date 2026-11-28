# Architecture decision records

One file per decision that is hard to reverse, surprising without context and the result of a real trade-off. The rules in `CLAUDE.md` and `.claude/rules/` say what to do; an ADR says why.

## Format

File `NNNN-kebab-title.md`, numbered in sequence (highest number + 1):

```md
# NNNN. Title

- Status: Accepted | Superseded by [NNNN](NNNN-title.md) | Deprecated
- Date: YYYY-MM-DD (when the decision was taken)

## Context
## Decision
## Alternatives considered
## Consequences
## Sources
```

Sources name the PR, commit, issue or rule file, and the Claude Code session file (`<uuid>.jsonl`) with its date when the decision was taken in a session. A section with nothing to record says so ("Not recorded") rather than guessing.

## Index

| # | Title | Status | Date |
|---|---|---|---|
| [0001](0001-menu-bar-app-and-root-service.md) | Menu bar app and a root service registered with SMAppService | Accepted | 2026-10-25 |
| [0002](0002-socket-protocol-validated-and-compatible.md) | Socket protocol: admin-only, validated in the service, compatible both ways | Accepted | 2026-10-25 |
| [0003](0003-charge-limit-backends.md) | Charge limit through macOS's native limit, with SMC keys below 80 % and on older firmware | Accepted | 2026-10-25 |
| [0004](0004-diagnostic-log-files-read-by-app.md) | Diagnostic log: daily files written by the service, read directly by the app | Accepted | 2026-11-03 |
| [0005](0005-re-register-service-on-bundle-change.md) | Re-register the service when the bundle path or build changes | Superseded by 0006 | 2026-10-25 |
| [0006](0006-keep-legacy-jauge-identifiers.md) | Keep the internal Jauge identifiers after the rename to ChargeKeeper | Accepted | 2026-10-25 |

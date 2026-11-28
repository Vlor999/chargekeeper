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

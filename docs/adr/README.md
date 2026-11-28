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
| [0007](0007-battery-safety-on-exit-and-recovery.md) | Never leave discharge on or sleep disabled after the service exits or crashes | Accepted | 2026-10-25 |
| [0008](0008-keep-awake-in-root-service.md) | Keep awake runs in the root service, with a sleep assertion and a closed list of durations | Accepted | 2026-11-20 |
| [0009](0009-lid-closed-keep-awake-on-battery.md) | Lid-closed keep awake is allowed on battery, guarded by a battery threshold | Accepted | 2026-11-20 |
| [0010](0010-warn-on-sleep-disabled-without-reason.md) | Warn when sleep is disabled with no known reason, and keep the sleep reset before an update exit | Accepted | 2026-11-20 |
| [0011](0011-continuous-powermetrics-in-service.md) | CPU, GPU and Neural Engine power from powermetrics running continuously in the root service | Accepted | 2026-11-08 |
| [0012](0012-fixed-power-sampling-intervals.md) | Power sampling interval: a closed list with Off, set in Settings | Accepted | 2026-11-09 |
| [0013](0013-nothing-runs-without-window.md) | The app runs nothing while no window is open | Accepted | 2026-10-25 |
| [0014](0014-english-ui-with-french-table.md) | English UI source with a French table, and an English-only repository | Accepted | 2026-10-25 |
| [0015](0015-dev-main-branch-model.md) | Work on dev; a merge to main with a new VERSION is the release | Accepted | 2026-10-25 |
| [0016](0016-release-pipeline-supply-chain.md) | Signed and notarized releases in CI, with third-party code pinned and fetched before secrets | Accepted | 2026-10-25 |
| [0017](0017-sparkle-updates-with-install-banner.md) | Sparkle silent updates, with an install banner in the menu | Accepted | 2026-10-27 |
| [0018](0018-no-explanatory-comments.md) | No comment explains code; exceptions and tracked debt use fixed one-line forms | Accepted | 2026-11-25 |

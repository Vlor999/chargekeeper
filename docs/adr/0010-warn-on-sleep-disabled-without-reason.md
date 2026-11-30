# 0010. Warn when sleep is disabled with no known reason, and keep the sleep reset before an update exit

- Status: Accepted
- Date: 2026-11-20

## Context

Sleep can stay disabled with no reason known to ChargeKeeper: a service that no longer runs, an old configuration, or another tool (Amphetamine, a manual `pmset`). The service also re-enables sleep before exiting for an update, which leaves a 1–2 s gap where a closed lid can sleep. The app checks nothing while its windows are closed ([0013](0013-nothing-runs-without-window.md)).

## Decision

- The app reads `SleepDisabled` (via `IOPMCopySystemPowerSettings`, looked up at run time because it is not in the public headers) when the menu or Settings opens, and shows a warning with a button to turn sleep back on when the service has no reason for it.
- The button sends `resetSleep`, which takes no argument and is refused while one of the service's own reasons needs sleep disabled.
- The reset before an update exit stays.

## Alternatives considered

Offered to the user on 2026-11-20: warn and remove the update gap by keeping sleep disabled during the update (rejected: sleep would stay disabled if the new version did not start); do nothing and note the limit in the PR.

## Consequences

- A Mac with sleep disabled and no window open is not warned (no polling).
- The warning also shows when another tool disables sleep on purpose.
- If the private setting lookup fails, the warning never shows.

## Sources

- Commit 60d982c and PR #35; `.claude/rules/project.md` § Security (`resetSleep`).
- Session `8de6f498-8302-4211-be38-eae9f3814e5a.jsonl` (2026-11-20): option chosen by the user; session `1c6e0928-27f8-4425-89f8-e9bfcba15893.jsonl` (2026-11-25): warning tested by the user before merge.

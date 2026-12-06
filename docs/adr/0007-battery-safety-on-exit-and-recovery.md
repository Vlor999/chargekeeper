# 0007. Never leave discharge on or sleep disabled after the service exits or crashes

- Status: Accepted
- Date: 2026-10-25 (sleep reset at start); extended to keep awake on 2026-11-20

## Context

The service turns on states that are harmful if left behind: forced discharge (SMC), `SleepDisabled` (for "keep awake until the limit", and later keep awake with the lid closed) and a sleep assertion. A crash, a kill or a power loss can end the service before it undoes them. A Mac left with sleep disabled in a bag can drain or overheat.

## Decision

- On stop and on the exit before an update (`stop()`, `exitForUpdate()`), the service turns discharge off and releases its sleep holds (`releaseSleepHolds()`).
- At every start, `recoverFromPreviousRun()` re-enables sleep before anything else and clears keep awake, unless the previous run ended with an update restart.
- Amended by [#104](https://github.com/Vlor999/chargekeeper/pull/104) (2026-12-05): the charging pause (`Runtime.chargingPaused`) and the return to the limit after it follow the same rule: cleared by `stop()`, and cleared at start (`pauseAtStart`) unless the previous run ended with an update restart.
- The update restart is marked in `state.json` (`updateRestart`) by `exitForUpdate()`, and the marker is consumed and saved at start, so a later crash or reboot cannot reuse it.
- A previous run that did not save the `exit` state is logged as a crash warning (not on a first start).

## Alternatives considered

During the keep awake review (2026-11-20), keeping sleep disabled across an update restart to close the 1–2 s gap was offered and rejected: if the new version did not start, sleep would stay disabled ([0010](0010-warn-on-sleep-disabled-without-reason.md)). An expiring update marker was discussed; consuming and saving the marker at start was kept instead (commit 15f75ce).

## Consequences

- With the lid closed, the Mac can sleep for a moment while the service restarts for an update.
- A keep awake session does not survive a crash, a forced restart or a power loss.

## Sources

- `.claude/rules/project.md` § Security (battery safety, keep awake cleared on stop and crash recovery).
- Commit b6f2fec (reset sleep setting on service start), PR #35, commits 15f75ce and 732a8ad, PR #60 (`recoverFromPreviousRun`, `releaseSleepHolds`), PR #104 (`pauseAtStart`).
- Session `8de6f498-8302-4211-be38-eae9f3814e5a.jsonl` (2026-11-20): review finding that keep awake came back after a crash, fixed to survive only an update.

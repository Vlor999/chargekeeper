# 0009. Lid-closed keep awake is allowed on battery, guarded by a battery threshold

- Status: Accepted
- Date: 2026-11-20

## Context

With the lid closed and on battery, a Mac kept awake can drain its battery or heat up in a bag. Reviewers of PR #35 flagged lid-closed on battery as a serious finding.

## Decision

User decision: the lid-closed option stays allowed on battery. On battery under a threshold (default 20 %, clamped 5–50 % in the service), keep awake turns off and writes a history entry with the level. Turning it on while already under the threshold switches it straight back off, and the history shows why.

## Alternatives considered

- Adapter only for the lid-closed option: offered, not chosen.
- No guard: offered, not chosen.
- A temperature guard and a higher minimum threshold, suggested by one reviewer: not taken, the finding was closed as matching the user's choice.

## Consequences

The review finding stays closed as a product choice; it is written in `.claude/rules/project.md` so later reviews do not reopen it.

## Sources

- `.claude/rules/project.md` § Security ("lid closed option is allowed on battery (user decision)").
- PR #35.
- Session `8de6f498-8302-4211-be38-eae9f3814e5a.jsonl` (2026-11-20): guard chosen before implementation, then kept when reviewers raised it.

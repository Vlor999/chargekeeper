# 0012. Power sampling interval: a closed list with Off, set in Settings

- Status: Accepted
- Date: 2026-11-09

## Context

After [0011](0011-continuous-powermetrics-in-service.md), the user asked why the interval was 5 s and wanted to set it. The value ends up in the arguments of a root process.

## Decision

- `PowerInterval`: Off, 1, 2, 5 (default), 10 or 30 s, stored in `Config.powerInterval`. Each case maps to a fixed `-i` argument; any other socket value fails to decode.
- Off stops `powermetrics`, clears the history and hides the graph. A change restarts `powermetrics` and keeps the history; each point records its own interval for gap splitting.
- The history window stays 5 min.
- While a window is open, the app refreshes every min(2 s, interval), at the user's request after trying 1 s.
- Amended by [#94](https://github.com/Vlor999/chargekeeper/pull/94) (2026-11-30): the app no longer refreshes on a timer. While a window is open it fetches the status when the service posts `statusChanged`, which it does at each new powermetrics sample (so at the sampling interval when power history is on) and when a tick or a command changes the status; at most one fetch per second (`minSecondsBetweenStatusFetches`).

## Alternatives considered

Offered to the user on 2026-11-09: a 1–60 s slider clamped by the service (rejected in favour of the closed list); no Off option; a graph duration other than 5 min.

## Consequences

- Measured cost at 1 s: about 3.2 % CPU, 6 MB; status replies up to about 41 KB at 1 s.
- `.claude/rules/project.md` states the user-set interval, the Off option and the costs.

## Sources

- PR #33; commit 9e5ac19; PR #94 (refresh on `statusChanged`); `Shared/Model.swift` (`PowerInterval`).
- Session `1423c34d-7115-4154-a9e9-76950d0d300e.jsonl` (2026-11-09): list, Off and 5 min window answered by the user; app refresh at min(2 s, interval) asked by the user.

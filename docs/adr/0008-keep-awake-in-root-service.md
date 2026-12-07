# 0008. Keep awake runs in the root service, with a sleep assertion and a closed list of durations

- Status: Accepted
- Date: 2026-11-20

## Context

The user wanted `caffeinate`-like behaviour in the app, including staying awake with the lid closed, which `caffeinate` does not prevent. The root service already set `SleepDisabled` for "keep awake until the limit".

## Decision

- Two levels: "Keep awake" holds an IOPM `PreventUserIdleSystemSleep` assertion (as `caffeinate -i`; the display may sleep), and an optional "even with the lid closed" sets `SleepDisabled`, OR-ed with the service's other reasons.
- Durations from a closed list: 30 min, 1 h, 2 h, 4 h, until turned off (`KeepAwakeDuration`); any other value fails to decode on the socket. The end is stored as an absolute date.
- The logic lives in the root service, so it holds after the app quits. Expiry and the battery threshold are checked in the existing 5 s loop: no new timer.
- Amended by [#83](https://github.com/Vlor999/chargekeeper/pull/83) (2026-11-30): the expiry has a one-shot timer, and the battery threshold is checked on power source changes and in the 30 s loop.
- Amended by [#100](https://github.com/Vlor999/chargekeeper/pull/100) (2026-12-05): these checks run in `tick()`, which runs only in full wake with no will-sleep pending (`tickGate`). A tick from any source (power source change, 30 s loop, end timer, `.status` request) is held during sleep and dark wake, so an end or a threshold crossed then is handled by the first tick after the full wake.
- If the assertion cannot be created, keep awake turns off, logs once and writes a history entry.
- Controls in the menu (toggle, duration, lid closed checkbox) and in Settings > Sleep (lid closed, threshold).

## Alternatives considered

Offered to the user on 2026-11-20: lid-closed toggle alone (`disablesleep` only); three levels (adding display-on, `caffeinate -d`); toggle without a timer; controls in the menu only. The two levels, timer plus "until off", and menu plus Settings were chosen. The lid closed checkbox was then added to the menu at the user's request.

## Consequences

- Battery guard and lid-closed policy: [0009](0009-lid-closed-keep-awake-on-battery.md). Exit and crash behaviour: [0007](0007-battery-safety-on-exit-and-recovery.md).
- No `chargekeeperctl` command for keep awake.

## Sources

- PR #35, PR #83, PR #100; `.claude/rules/project.md` § Validation and § Security; `Shared/Model.swift` (`KeepAwakeDuration`).
- Session `8de6f498-8302-4211-be38-eae9f3814e5a.jsonl` (2026-11-20): levels, duration, guard and placement answered by the user.

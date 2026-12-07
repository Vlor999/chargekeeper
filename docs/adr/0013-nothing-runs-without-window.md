# 0013. The app runs nothing while no window is open

- Status: Accepted
- Date: 2026-10-25 (rule); window counting fixed on 2026-11-25

## Context

A menu bar app stays launched all day, and most of the time none of its windows (menu, Settings, dashboard) is visible. Animations and status polling cost CPU and wakeups for nothing then.

## Decision

- The app runs no timer, animation or polling while no window is on screen. The status refresh timer is scheduled when the visible-window count goes above 0 and invalidated at 0. The power flow animates only while visible.
- Amended by [#94](https://github.com/Vlor999/chargekeeper/pull/94) (2026-11-30): there is no status refresh timer. The app registers for the service's `statusChanged` Darwin notification when the visible-window count goes above 0 and cancels it (`notify_cancel`) at 0, with any pending fetch unless a banner waits for it.
- Windows are counted from their occlusion state (`WindowVisibility`), not from `onAppear`/`onDisappear`, because closing the menu, Settings or the dashboard does not tear their views down.
- Work that must go on without a window lives in the root service. The only continuous one is `powermetrics` ([0011](0011-continuous-powermetrics-in-service.md)); keep awake reuses the service's existing 5 s loop ([0008](0008-keep-awake-in-root-service.md)).
- Amended by [#83](https://github.com/Vlor999/chargekeeper/pull/83) (2026-11-30) and [#100](https://github.com/Vlor999/chargekeeper/pull/100) (2026-12-05): the service has no 5 s loop. Keep awake has a one-shot end timer, and its battery threshold is checked on every tick (power source changes, the 30 s loop, `.status` requests); ticks run only in full wake.
- Service events reach the app through Darwin notifications; Sparkle calls its delegate on its own schedule.
- Amended by [#99](https://github.com/Vlor999/chargekeeper/pull/99) and [#106](https://github.com/Vlor999/chargekeeper/pull/106) (2026-12-05): a banner notification received with no window open makes one `.status` fetch, without power history, because the banner needs the service's state and the notification carries none. That fetch dates from the first banners ([#19](https://github.com/Vlor999/chargekeeper/pull/19), 2026-10-30); #99 queues the banners and puts the fetch under the one-fetch-per-second throttle of `statusChanged` (a pending fetch with banners waiting is kept when the last window closes), and #106 adds the `keepAwakeLowBattery` banner to `heatProtect`, `limitReached`, `calibrationNeedsAdapter` and `calibrationDone`.
- After a UI change, CPU and memory are measured with the menu closed.

## Alternatives considered

Not recorded for the rule itself. For PR #49, the timer-only fix without the occlusion count was measured (6–7 % CPU, rising wakeups) and rejected.

## Consequences

- A covered or minimized dashboard or Settings window stops refreshing (validated by the user in PR #49).
- Checks that need the app (the sleep warning of [0010](0010-warn-on-sleep-disabled-without-reason.md)) run only when a window opens.
- Socket polling at 1–2 s while a window is open remains (issue #53).
  - Amended by [#94](https://github.com/Vlor999/chargekeeper/pull/94) (2026-11-30): socket polling is gone (issue #53 closed); an open window fetches only on `statusChanged`.

## Sources

- `.claude/rules/project.md` § Validation; commit e827a71 (pause animation and polling while no window is open).
- PR #49 (issue #45), with menu-closed measurements; issue #53, closed by PR #94; PR #83 (no 5 s loop), PR #19 (banner fetch with no window), PR #99 (throttled), PR #106 (keep awake banner), PR #100 (ticks only in full wake).
- Session `14c501bc-6dc3-4e47-9d36-64bf41fd5ecf.jsonl` (2026-11-25): user asked to stop the timer firing every 1–2 s with no window; session `1bce4229-4b17-4a84-a68c-d9b8cf4face4.jsonl` (2026-11-25): demo and measurements.

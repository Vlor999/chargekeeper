# 0013. The app runs nothing while no window is open

- Status: Accepted
- Date: 2026-10-25 (rule); window counting fixed on 2026-11-25

## Context

A menu bar app stays launched all day, and most of the time none of its windows (menu, Settings, dashboard) is visible. Animations and status polling cost CPU and wakeups for nothing then.

## Decision

- The app runs no timer, animation or polling while no window is on screen. The status refresh timer is scheduled when the visible-window count goes above 0 and invalidated at 0. The power flow animates only while visible.
- Windows are counted from their occlusion state (`WindowVisibility`), not from `onAppear`/`onDisappear`, because closing the menu, Settings or the dashboard does not tear their views down.
- Work that must go on without a window lives in the root service. The only continuous one is `powermetrics` ([0011](0011-continuous-powermetrics-in-service.md)); keep awake reuses the service's existing 5 s loop ([0008](0008-keep-awake-in-root-service.md)).
- Service events reach the app through Darwin notifications; Sparkle calls its delegate on its own schedule.
- After a UI change, CPU and memory are measured with the menu closed.

## Alternatives considered

Not recorded for the rule itself. For PR #49, the timer-only fix without the occlusion count was measured (6–7 % CPU, rising wakeups) and rejected.

## Consequences

- A covered or minimized dashboard or Settings window stops refreshing (validated by the user in PR #49).
- Checks that need the app (the sleep warning of [0010](0010-warn-on-sleep-disabled-without-reason.md)) run only when a window opens.
- Socket polling at 1–2 s while a window is open remains (issue #53).

## Sources

- `.claude/rules/project.md` § Validation; commit e827a71 (pause animation and polling while no window is open).
- PR #49 (issue #45), with menu-closed measurements; issue #53.
- Session `14c501bc-6dc3-4e47-9d36-64bf41fd5ecf.jsonl` (2026-11-25): user asked to stop the timer firing every 1–2 s with no window; session `1bce4229-4b17-4a84-a68c-d9b8cf4face4.jsonl` (2026-11-25): demo and measurements.

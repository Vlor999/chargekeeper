# 0017. Sparkle silent updates, with an install banner in the menu

- Status: Accepted
- Date: 2026-10-27

## Context

Sparkle checks every 6 h, downloads updates silently (`SUAutomaticallyUpdate`) and installs them when the app quits. A menu bar app rarely quits, so an update could wait for days.

## Decision

- Once an update is downloaded, the menu shows a banner "ChargeKeeper X is ready" with "Install and Restart", using Sparkle's `updater(_:willInstallUpdateOnQuit:immediateInstallationBlock:)` hook. Ignoring it keeps install on quit.
- The new service binary is detected by the running service, which exits for the update ([0007](0007-battery-safety-on-exit-and-recovery.md)) and restarts on it.
- Nothing new runs while the menu is closed: Sparkle calls the delegate when a download completes.

## Alternatives considered

A badge on the settings button, as in PR Radar: not taken, the banner sits at the top of the menu.

## Consequences

Not tested end to end against a real appcast when merged.

## Sources

- PR #14; `project.yml` (`SUAutomaticallyUpdate`, `SUScheduledCheckInterval`).

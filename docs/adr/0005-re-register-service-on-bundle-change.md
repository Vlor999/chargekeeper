# 0005. Re-register the service when the bundle path or build changes

- Status: Superseded by [0006](0006-keep-legacy-jauge-identifiers.md)
- Date: 2026-10-25

## Context

`SMAppService` keeps the program path of the first registration until reboot. The rename to ChargeKeeper moved the service program from `jaugectl` to `chargekeeperctl`.

## Decision

The app stored the bundle path and build it registered with, and registered the service again when either changed, so launchd ran the current bundle's service.

## Alternatives considered

Manual migration (restart the Mac once after the update), which replaced this decision the same day.

## Consequences

Reverted in commit a4ac1e3: re-registering at each build change cost a service restart per update, and the only install to migrate was the maintainer's. See [0006](0006-keep-legacy-jauge-identifiers.md).

## Sources

- Commit 1f2a397 (added), commit a4ac1e3 (dropped), both in PR #7.

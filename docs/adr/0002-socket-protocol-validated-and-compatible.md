# 0002. Socket protocol: admin-only, validated in the service, compatible both ways

- Status: Accepted
- Date: 2026-10-25 (socket); compatibility rules applied from 2026-10-27 (PR #12) on

## Context

The app and the CLI talk to the root service over a Unix socket. Any value they send ends up in root code (SMC writes, `powermetrics` arguments, sleep settings). Sparkle updates the app first and the service restarts on the new binary afterwards, and a user can run an older app against a newer service, so both sides see mismatched versions.

## Decision

- Socket `/var/run/jauge.sock`, owned `root:admin`, mode `0660`. One JSON request and one JSON reply per connection, with a send/receive timeout.
- The service validates or clamps every input in `mutate` (`Daemon/Daemon.swift`). Settings that reach an external command or a timer are closed enums that fail to decode outside their list (`PowerInterval`, `KeepAwakeDuration`); numeric settings are clamped (keep awake battery threshold 5–50 %, log retention 1–90 days).
- Compatibility both ways:
  - new `Status`, `Config`, `Saved` and `Runtime` fields are optional or decoded leniently with a default;
  - new request flags go inside an existing command's object, where an older service ignores them (`status(soc:)`);
  - renamed Swift fields and commands keep their wire key through `CodingKeys`, pinned by fixture tests;
  - history entries are structured events that also carry their English text, so an older app shows the text of an event it does not know.
- Push from service to app uses Darwin notifications (`notify_register_dispatch`), not polling.

## Alternatives considered

Not recorded for the transport. For renames, changing the wire keys was rejected in PR #57: it would break an app and a service of different versions.

## Consequences

- Socket path, Darwin notification names and `state.json` keys cannot be renamed without a migration ([0006](0006-keep-legacy-jauge-identifiers.md)).
- An older service that cannot decode a new command closes the connection, which the app reports as "service not running" (tracked in issue #59).
  - Amended by [#80](https://github.com/Vlor999/chargekeeper/pull/80) (2026-11-30) and [#102](https://github.com/Vlor999/chargekeeper/pull/102) (2026-12-05): the app tells it apart from a stopped service. A connection closed without a reply is `ClientError.closedWithoutReply`, shown as "ChargeKeeper service did not answer this request: it may be older than the app. Install the latest update, then restart the Mac." in the Dashboard (#80) and on the menu's detail line (#102).
- Large payloads (power history, health series) are sent only on explicit request, so the periodic status stays small.

## Sources

- `.claude/rules/project.md` § Security; `README.md` § How it works.
- PR #12 (optional `Status.ports`), PR #17 (optional fields, Darwin notification for calibration), PR #27 (lenient `Config`), PR #31 (`status(soc:)` compatible both ways), PR #57 (wire keys kept, fixture tests), commit d59d279 (structured history events with English text).
- Issue #59 (older service reported as stopped), closed by PR #80; issue #79 (same message in the menu), closed by PR #102.

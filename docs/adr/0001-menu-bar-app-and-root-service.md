# 0001. Menu bar app and a root service registered with SMAppService

- Status: Accepted
- Date: 2026-10-25

## Context

Limiting the charge means writing SMC keys, calling the private PowerUI charge limit and changing system sleep settings (`pmset`-level `SleepDisabled`). All of these need root. The limit must also hold while the app is closed or has quit.

## Decision

- Two programs from one bundle: the SwiftUI menu bar app (`App/`) and `chargekeeperctl daemon`, a root service registered with `SMAppService.daemon` (`Daemon/com.vlor999.jauge.daemon.plist`).
- The service owns all charging logic (policy, schedule, calibration, heat protection, keep awake). The app and the `chargekeeperctl` CLI are clients over a local socket ([0002](0002-socket-protocol-validated-and-compatible.md)).
- Code shared by both lives in `Shared/`: model, pure policy, socket client, with no AppKit, SwiftUI or IOKit, so `make check` can compile and test it with `swiftc` alone. C/ObjC for SMC and PowerUI stays in `Daemon/Native.m` behind `Native.h`.

## Alternatives considered

Not recorded: the decision predates the available session transcripts.

## Consequences

- Every socket input reaches root code, hence the validation rules of [0002](0002-socket-protocol-validated-and-compatible.md).
- Quitting the app does not stop the limit, keep awake or power sampling.
- The service and the app can run different versions after an update, so the protocol must stay compatible both ways.
- Hardware code (SMC, PowerUI, IOKit) is not unit tested; logic is kept in `Shared/` to stay testable (`.claude/rules/test.md`).

## Sources

- Commit 6d9379f (Jauge 1.0.0: menu bar app + root service via SMAppService).
- `README.md` § How it works, `CLAUDE.md`, `.claude/rules/swift.md`, `.claude/rules/test.md`.

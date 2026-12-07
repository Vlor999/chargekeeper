# 0003. Charge limit through macOS's native limit, with SMC keys below 80 % and on older firmware

- Status: Accepted
- Date: 2026-10-25

## Context

Apple silicon MacBooks expose two ways to stop charging: Apple's Manual Charge Limit (macOS 26 and later, reachable through the private PowerUI framework, range 80–100 %) and SMC keys that inhibit charging or force discharge.

## Decision

- macOS 26+: the service sets Apple's Manual Charge Limit through PowerUI for limits of 80 % and above. Below 80 %, it holds the level by alternating battery and adapter with the SMC discharge key `CHIE` (`holdBelowNativeLimitByDischargePulses`).
- Older firmware: SMC keys `CHTE` or `CH0B`/`CH0C` stop charging, `CHIE`/`CH0I` force discharge.
- The strategy is picked at service start (`LimitStrategy`: `nativeLimit`, `smcInhibit`) and logged.
- The Apple Charge Limit set in System Settings is read every 10 min (a synchronous call to powerd on the main queue) and reported, so the app can explain when macOS charges past ChargeKeeper's limit.

## Alternatives considered

Not recorded: the decision predates the available session transcripts.

## Consequences

- Depends on a private framework and on undocumented SMC keys; both can change with a macOS or firmware release.
- Discharge must never be left on: see [0007](0007-battery-safety-on-exit-and-recovery.md).
- PowerUI reads can fail (`-1`); only an enabled limit in 50–99 % is reported (commit dfe9714).

## Sources

- `README.md` § How it works; `Daemon/Hardware.swift`, `Daemon/Native.m`, `Daemon/DaemonConstants.swift` (`nativeChargeLimitPercentRange`).
- PR #60 (`LimitStrategy`, `holdBelowNativeLimitByDischargePulses`), PR #21 and commit dfe9714 (Apple Charge Limit read every 10 min).

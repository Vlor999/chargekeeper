import Foundation

enum Action: Equatable {
    case charge(to: Int)
    case hold(at: Int)
    case discharge
}

struct Inputs {
    var percent: Int
    var adapter: Bool
    var temperature: Double?
    var now: Date
}

struct PortControllerReading {
    var maxPowerMilliwatts: Int
}

func adapterPowerContract(_ ports: [PortControllerReading]) -> Bool? {
    ports.isEmpty ? nil : ports.contains { $0.maxPowerMilliwatts > 0 }
}

func adapterConnected(externalConnected: Bool, powerContract: Bool?, fromPowerContract: Bool) -> Bool {
    guard fromPowerContract, let powerContract else { return externalConnected }
    return powerContract
}

// exception: ExternalConnected still reads false for up to ~50 ms after CHIE turns off, while the PD contract holds (trace of 2026-12-18 on M4 Pro / macOS 27.2.1, https://github.com/Vlor999/chargekeeper/issues/70)
func adapterReadsFromPowerContract(dischargeForced: Bool, dischargeEndedAt: Date?, now: Date) -> Bool {
    guard !dischargeForced else { return true }
    guard let dischargeEndedAt else { return false }
    return (0..<externalConnectedLagAfterDischarge).contains(now.timeIntervalSince(dischargeEndedAt))
}

func decide(_ c: Config, _ r: inout Runtime, _ i: Inputs) -> Action {
    let action = policy(c, &r, i)
    if case .hold = action {} else { r.holdLevel = nil }
    return action
}

func pauseAllowed(_ r: Runtime, adapter: Bool) -> Bool {
    adapter && r.calibration == nil && !r.topUp
}

func pauseCharging(_ r: inout Runtime, adapter: Bool) {
    guard pauseAllowed(r, adapter: adapter) else { return }
    r.chargingPaused = true
    r.discharge = false
    r.holdLevel = nil
}

func endPause(_ r: inout Runtime) {
    guard r.chargingPaused else { return }
    r.chargingPaused = false
    r.returnsToLimitAfterPause = true
    r.holdLevel = nil
}

func clearPause(_ r: inout Runtime) {
    r.chargingPaused = false
    r.returnsToLimitAfterPause = false
}

func pauseAtStart(_ r: Runtime, updateRestart: Bool) -> Runtime {
    var started = r
    if !updateRestart { clearPause(&started) }
    return started
}

func resumeFromPause(_ r: inout Runtime) {
    guard r.chargingPaused || r.returnsToLimitAfterPause else { return }
    clearPause(&r)
    r.holdLevel = nil
}

func clampedChargeLimit(_ n: Int) -> Int {
    min(max(n, chargeLimitPercentRange.lowerBound), chargeLimitPercentRange.upperBound)
}

func pauseEnds(on cmd: Command, limit: Int) -> Bool {
    switch cmd {
    case .setLimit(let n): clampedChargeLimit(n) != limit
    case .dischargeTo, .topUp(true), .calibrate(true): true
    case .setConfig(let c): clampedChargeLimit(c.limit) != limit
    default: false
    }
}

private func hold(_ level: Int, _ r: inout Runtime) -> Action {
    if r.holdLevel == nil { r.holdLevel = level }
    return .hold(at: r.holdLevel!)
}

private func policy(_ c: Config, _ r: inout Runtime, _ i: Inputs) -> Action {
    let pct = i.percent
    if i.adapter { r.noAdapterSince = nil }
    else if unplugUnconfirmed(&r, now: i.now) { return .hold(at: pct) }
    else { r.topUp = false; endPause(&r) }
    if pct <= c.limit || r.topUp || r.calibration != nil { r.returnsToLimitAfterPause = false }
    if r.discharge && pct <= c.limit { r.discharge = false }

    if let phase = r.calibration, let action = calibrationAction(phase, c, &r, i) { return action }

    guard i.adapter else {
        r.state = .discharging
        return .charge(to: r.topUp ? 100 : c.limit)
    }

    if r.topUp {
        r.state = .topup
        return pct >= 100 ? hold(100, &r) : .charge(to: 100)
    }

    if r.chargingPaused && !r.discharge {
        r.state = .pause
        return hold(pct, &r)
    }

    if pct > c.limit && (r.discharge || c.drainAboveLimitOnAdapter) {
        r.state = .discharging
        return .discharge
    }
    if pct >= c.limit {
        r.isRefillingToLimit = false
        r.state = .pause
        return hold(r.returnsToLimitAfterPause && c.limit >= nativeChargeLimitPercentRange.lowerBound ? c.limit : pct, &r)
    }

    updateHeatBlock(c, &r, i)
    if r.heatBlocked { r.state = .heatProtect; return hold(pct, &r) }

    if pct < c.limit - c.idleRange { r.isRefillingToLimit = true }
    if c.idle && !r.isRefillingToLimit {
        r.state = .idle
        return hold(pct, &r)
    }
    r.state = .charging
    return .charge(to: c.limit)
}

private func unplugUnconfirmed(_ r: inout Runtime, now: Date) -> Bool {
    guard r.chargingPaused || r.returnsToLimitAfterPause else { return false }
    let since = min(r.noAdapterSince ?? now, now)
    r.noAdapterSince = since
    return now.timeIntervalSince(since) < unplugConfirmDelay
}

func unplugConfirmationDue(_ r: Runtime) -> Date? {
    guard r.chargingPaused || r.returnsToLimitAfterPause, let since = r.noAdapterSince else { return nil }
    return since.addingTimeInterval(unplugConfirmDelay)
}

func settleUnplugBeforeSleep(_ r: inout Runtime, powerContract: Bool?) {
    guard r.noAdapterSince != nil, let powerContract else { return }
    if powerContract { r.noAdapterSince = nil } else { endPause(&r) }
}

private func calibrationAction(_ phase: CalibrationPhase, _ c: Config, _ r: inout Runtime, _ i: Inputs) -> Action? {
    let pct = i.percent
    r.state = .calibration
    switch phase {
    case .chargeFull, .rechargeFull:
        if pct >= 100 { advance(&r, to: phase == .chargeFull ? .dischargeTo10 : .hold, i.now); return hold(100, &r) }
        return .charge(to: 100)
    case .dischargeTo10:
        if pct <= 10 { advance(&r, to: .rechargeFull, i.now); return .charge(to: 100) }
        return .discharge
    case .hold:
        return calibrationRestAction(&r, i)
    case .returnToLimit:
        if pct > c.limit { return .discharge }
        r.calibration = nil
        r.phaseStart = nil
        return nil
    }
}

private func calibrationRestAction(_ r: inout Runtime, _ i: Inputs) -> Action {
    if i.adapter {
        if r.phaseStart == nil { r.phaseStart = i.now }
        if i.now.timeIntervalSince(r.phaseStart!) >= calibrationRestDuration { advance(&r, to: .returnToLimit, i.now) }
    } else if i.percent < 100 {
        advance(&r, to: .rechargeFull, i.now)
        return .charge(to: 100)
    } else {
        restartRestOnReplug(&r)
    }
    return hold(100, &r)
}

private func restartRestOnReplug(_ r: inout Runtime) { r.phaseStart = nil }

private func updateHeatBlock(_ c: Config, _ r: inout Runtime, _ i: Inputs) {
    guard c.heatProtect, let t = i.temperature else { r.heatBlocked = false; return }
    let hysteresisOver = r.heatSince.map { i.now.timeIntervalSince($0) >= heatProtectHysteresis } ?? true
    if !r.heatBlocked && t > c.maxTemp && hysteresisOver { r.heatBlocked = true; r.heatSince = i.now }
    else if r.heatBlocked && t <= c.maxTemp && hysteresisOver { r.heatBlocked = false; r.heatSince = i.now }
}

private func advance(_ r: inout Runtime, to p: CalibrationPhase, _ now: Date) {
    r.calibration = p
    r.phaseStart = now
    r.holdLevel = nil
}

func calibrationFinished(from: CalibrationPhase?, to: CalibrationPhase?) -> Bool {
    from == .hold && to == .returnToLimit
}

func calibrationNeedsAdapter(_ p: CalibrationPhase?) -> Bool {
    p == .chargeFull || p == .rechargeFull || p == .hold
}

struct AdapterNoticeState: Equatable {
    var waitingSince: Date?
    var lastNotice: Date?
    var reminded = false
}

enum AdapterNotice: Equatable { case none, first, reminder }

func adapterNotice(phase: CalibrationPhase?, adapter: Bool, now: Date, _ s: inout AdapterNoticeState) -> AdapterNotice {
    guard calibrationNeedsAdapter(phase) && !adapter else { s.waitingSince = nil; s.reminded = false; return .none }
    guard let since = s.waitingSince else {
        s.waitingSince = now
        if noticeGapRunning(since: s.lastNotice, now: now) { return .none }
        s.lastNotice = now
        return .first
    }
    guard reminderDue(waitingSince: since, reminded: s.reminded, now: now) else { return .none }
    s.reminded = true
    s.lastNotice = now
    return .reminder
}

private func noticeGapRunning(since lastNotice: Date?, now: Date) -> Bool {
    lastNotice.map { now.timeIntervalSince($0) < adapterNoticeGap } ?? false
}

private func reminderDue(waitingSince: Date, reminded: Bool, now: Date) -> Bool {
    !reminded && now.timeIntervalSince(waitingSince) >= adapterReminderAfter
}

func calibrationStep(_ p: CalibrationPhase) -> (step: Int, of: Int) {
    let all = CalibrationPhase.allCases
    return (all.firstIndex(of: p)! + 1, all.count)
}

func calibrationTargetPercent(_ p: CalibrationPhase, limit: Int) -> Int? {
    switch p {
    case .chargeFull, .rechargeFull: 100
    case .dischargeTo10: 10
    case .hold: nil
    case .returnToLimit: limit
    }
}

func calibrationRestRemaining(phaseStart: Date?, now: Date) -> TimeInterval {
    max(0, calibrationRestDuration - now.timeIntervalSince(phaseStart ?? now))
}

private func milliamps(amperage: Int?, watts: Double) -> Double {
    amperage.map(Double.init) ?? watts * 1000 / nominalThreeCellPackVolts
}

func timeToTarget(percent: Int, target: Int, capacity: Int?, amperage: Int?, watts: Double) -> TimeInterval? {
    guard let capacity, capacity > 0, target != percent else { return nil }
    let mA = milliamps(amperage: amperage, watts: watts)
    let charging = target > percent
    guard abs(mA) >= minEstimableCurrentMilliamps, charging == (mA > 0) else { return nil }
    let mAhPerPercent = Double(capacity) / 100
    let hours = charging ? chargeHours(from: percent, to: target, mAhPerPercent: mAhPerPercent, milliamps: mA)
                         : Double(target - percent) * mAhPerPercent / mA
    let t = hours * secondsPerHour
    return t <= maxTimeEstimate ? max(t, minTimeEstimate) : nil
}

private func chargeHours(from percent: Int, to target: Int, mAhPerPercent: Double, milliamps mA: Double) -> Double {
    let taperStartMA = mA / taperCurrentShare(atPercent: percent)
    let fullCurrentHours = Double(max(0, min(target, chargeTaperStartPercent) - percent)) * mAhPerPercent / mA
    guard target > chargeTaperStartPercent else { return fullCurrentHours }
    let taperSpanMAh = Double(100 - chargeTaperStartPercent) * mAhPerPercent
    let taperHours = taperSpanMAh / ((1 - chargeTaperEndCurrentFraction) * taperStartMA)
        * log(taperCurrentShare(atPercent: percent) / taperCurrentShare(atPercent: target))
    return fullCurrentHours + taperHours
}

private func taperCurrentShare(atPercent p: Int) -> Double {
    let intoTaper = Double(max(0, p - chargeTaperStartPercent)) / Double(100 - chargeTaperStartPercent)
    return 1 - (1 - chargeTaperEndCurrentFraction) * intoTaper
}

struct PastLimitReading {
    var action: Action
    var state: ChargeState
    var currentReflectsThisMode: Bool
    var serviceInControl: Bool
    var adapter: Bool
    var limit: Int
    var percent: Int
    var amperageMilliamps: Int?
    var watts: Double
}

struct HoldStart {
    var level: Int
    var lowestPercent: Int
}

// exception: macOS 26.4+ now and then charges to 100 % to recalibrate the gauge, a cause readable only with a private entitlement, so the episode is detected from its effect (https://github.com/Vlor999/chargekeeper/commit/baf88803900433fb05626892d550d114dee14677)
func pastLimitEpisode(_ r: PastLimitReading, since: inout Date?, holdStart: inout HoldStart?, now: Date) -> Int? {
    guard r.adapter else { since = nil; return nil }
    guard let held = serviceHeldLevel(r.action, state: r.state, limit: r.limit) else { since = nil; holdStart = nil; return nil }
    let start = continuedHold(holdStart, level: held, percent: r.percent)
    holdStart = start
    guard r.percent > held else { since = nil; return nil }
    let charging = milliamps(amperage: r.amperageMilliamps, watts: r.watts) >= minEstimableCurrentMilliamps
    let chargedFromHoldStart = r.percent >= max(held, start.lowestPercent) + nativeChargeLimitStepPercent
    guard since == nil, r.currentReflectsThisMode, r.serviceInControl, chargedFromHoldStart, charging else { return nil }
    since = now
    return held
}

private func continuedHold(_ previous: HoldStart?, level: Int, percent: Int) -> HoldStart {
    guard let previous, previous.level == level else { return HoldStart(level: level, lowestPercent: percent) }
    return HoldStart(level: level, lowestPercent: min(previous.lowestPercent, percent))
}

private func serviceHeldLevel(_ a: Action, state: ChargeState, limit: Int) -> Int? {
    switch a {
    case .hold(let level) where state == .pause: level
    case .discharge where state == .discharging: limit
    default: nil
    }
}

func userChargeLimit(enabled: Int, limit: Int) -> Int? {
    enabled == 1 && systemSettingsChargeLimitPercentRange.contains(limit) ? limit : nil
}

enum CalibrationNotice: Equatable {
    case rememberWithoutBanner(Date)
    case notify
    case none
}

func calibrationNotice(end: Date?, handled: Date?) -> CalibrationNotice {
    guard let handled else { return .rememberWithoutBanner(end ?? .distantPast) }
    guard let end, end > handled else { return .none }
    return .notify
}

func calibrationSummary(before b: BatterySnapshot?, after a: BatterySnapshot) -> String {
    func span(_ x: String?, _ y: String?) -> String? { y.map { y in x.map { "\($0)→\(y)" } ?? y } }
    func pct(_ h: Double?) -> String? { h.map { String(format: "%.1f", $0) } }
    return [span(b?.fullChargeCapacityMAh.map(String.init), a.fullChargeCapacityMAh.map(String.init)).map { "\($0) mAh" },
            span(pct(b?.healthPercent), pct(a.healthPercent)).map { "health \($0) %" },
            a.cycleCount.map { "\($0) cycles" }].compactMap { $0 }.joined(separator: ", ")
}

enum ServiceNotice: Equatable { case heatProtect, limitReached }

struct NoticeLatch: Equatable {
    var limitNoticeSent = false
    var previousLimit: Int?
}

func serviceNotices(from prev: ChargeState, to now: ChargeState, adapter: Bool, limit: Int, chargingPaused: Bool = false, latch l: inout NoticeLatch) -> [ServiceNotice] {
    let limitChanged = l.previousLimit != limit
    l.previousLimit = limit
    if limitChanged || !adapter { l.limitNoticeSent = false }
    guard adapter else { return [] }
    var out: [ServiceNotice] = []
    if heatProtectStarted(from: prev, to: now) { out.append(.heatProtect) }
    if !chargingPaused && limitReached(from: prev, to: now, limitChanged: limitChanged) && !l.limitNoticeSent {
        l.limitNoticeSent = true
        out.append(.limitReached)
    }
    return out
}

private func heatProtectStarted(from prev: ChargeState, to now: ChargeState) -> Bool {
    now == .heatProtect && prev != .heatProtect
}

private func limitReached(from prev: ChargeState, to now: ChargeState, limitChanged: Bool) -> Bool {
    now == .pause && prev == .charging && !limitChanged
}

func ledColor(_ c: Config, _ r: Runtime, adapter: Bool, percent: Int) -> LEDColor {
    if let o = r.ledOverride { return o }
    switch c.led {
    case .system: return .system
    case .alwaysOff: return .off
    case .indicate:
        guard adapter else { return .system }
        switch r.state {
        case .pause, .idle: return .green
        case .topup: return percent >= 100 ? .green : .orange
        case .discharging: return c.ledBlinkDischarge ? .orangeBlink : .orange
        case .calibration: return r.calibration == .dischargeTo10 || r.calibration == .returnToLimit
            ? (c.ledBlinkDischarge ? .orangeBlink : .orange) : .orange
        case .charging, .heatProtect, .exit: return .orange
        }
    }
}

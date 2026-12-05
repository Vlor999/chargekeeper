import Foundation

func keepAwakeEnd(_ d: KeepAwakeDuration, now: Date) -> KeepAwake {
    d == .untilOff ? .untilTurnedOff : .until(now.addingTimeInterval(TimeInterval(d.rawValue * 60)))
}

func keepAwakeUntil(_ keepAwake: KeepAwake, now: Date, adapter: Bool, percent: Int, minBattery: Int) -> KeepAwake {
    guard !keepAwake.hasEnded(at: now), adapter || percent >= minBattery else { return .off }
    return keepAwake
}

func clampedKeepAwakeMinBattery(_ v: Int) -> Int {
    min(max(v, keepAwakeMinBatteryPercentRange.lowerBound), keepAwakeMinBatteryPercentRange.upperBound)
}

func keepAwakeAtStart(_ keepAwake: KeepAwake, updateRestart: Bool) -> KeepAwake { updateRestart ? keepAwake : .off }

func unexplainedSleepDisabled(systemSleepDisabled: Bool?, serviceSleepDisabled: Bool?) -> Bool {
    systemSleepDisabled == true && serviceSleepDisabled != true
}

func sleepDisabledWanted(_ c: Config, _ a: Action, state: ChargeState, adapter: Bool, keepAwake: Bool) -> Bool {
    let dischargingOnAdapter = adapter && a == .discharge
    let chargingToLimitAwake = adapter && c.disableSleepUntilLimit && state == .charging
    let keepAwakeWithLidClosed = keepAwake && c.keepAwakeWithLidClosed
    return dischargingOnAdapter || chargingToLimitAwake || keepAwakeWithLidClosed
}

enum TickGate: Equatable { case run, holdWithDischargeOff, holdReleasingSleepHolds }

func tickGate(systemCapabilities: Int?, willSleepPending: Bool) -> TickGate {
    guard let systemCapabilities else { return .holdReleasingSleepHolds }
    let fullWake = systemCapabilities & systemCapabilityGraphics != 0
    return fullWake && !willSleepPending ? .run : .holdWithDischargeOff
}

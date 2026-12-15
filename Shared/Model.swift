import Foundation

enum ChargeState: String, Codable {
    case charging = "Charging", pause = "Pause", idle = "Idle", discharging = "Discharging"
    case topup = "FullCharge", heatProtect = "HeatProtect", calibration = "Calibration", exit = "Exit"
}

enum CalibrationPhase: String, Codable, CaseIterable {
    case chargeFull, dischargeTo10, rechargeFull, hold, returnToLimit
}

enum LogLevel: String, CaseIterable, Comparable {
    case info, warn, error

    var severity: Int {
        switch self {
        case .info: return 0
        case .warn: return 1
        case .error: return 2
        }
    }

    static func < (a: LogLevel, b: LogLevel) -> Bool { a.severity < b.severity }
}

enum PowerInterval: Int, Codable, CaseIterable { case off = 0, s1 = 1, s2 = 2, s5 = 5, s10 = 10, s30 = 30 }

enum KeepAwakeDuration: Int, Codable, CaseIterable { case m30 = 30, h1 = 60, h2 = 120, h4 = 240, untilOff = 0 }

enum KeepAwake: Equatable {
    case off, until(Date), untilTurnedOff

    private static let untilTurnedOffOnWire = Date.distantFuture

    init(wireUntil: Date?) {
        switch wireUntil {
        case nil: self = .off
        case Self.untilTurnedOffOnWire?: self = .untilTurnedOff
        case let end?: self = .until(end)
        }
    }

    var wireUntil: Date? {
        switch self {
        case .off: nil
        case .until(let end): end
        case .untilTurnedOff: Self.untilTurnedOffOnWire
        }
    }

    var isOn: Bool { self != .off }

    func hasEnded(at now: Date) -> Bool {
        guard case .until(let end) = self else { return false }
        return end <= now
    }
}

enum LEDColor: String, Codable, CaseIterable { case system, off, green, orange, orangeBlink }

enum LEDSetting: String, Codable, CaseIterable { case system, indicate, alwaysOff }

enum TaskAction: String, Codable, CaseIterable {
    case setLimit, calibrate, topUp, pause, dischargeTo, lowPowerOn, lowPowerOff
}

enum Repeat: String, Codable, CaseIterable { case never, daily, weekdays, weekly, biweekly, monthly, yearly }

struct ScheduledTask: Codable, Identifiable, Hashable {
    var id = UUID()
    var enabled = true
    var action: TaskAction = .calibrate
    var value = 80
    var repeatRule: Repeat = .monthly
    var start = Date()
    var created = Date()
    var lastRun: Date?
}

enum HistoryEvent: String, Codable {
    case calibrationStarted, calibrationStopped, calibrationPhase, calibrationDone, calibrationEnded
    case taskRun, taskSkipped, limitChanged, heatProtect, calibrationNeedsAdapter, chargedPastLimit
    case keepAwakeTimeUp = "keepAwakeEnded"
    case keepAwakeLowBattery
    case keepAwakeFailed
}

struct HistoryEntry: Codable, Hashable {
    var date: Date
    var text: String
    var event: HistoryEvent?
    var phase: CalibrationPhase?
    var action: TaskAction?
    var caughtUpOnWake: Bool?
    var percent: Int?
    var temperature: Double?
    var capacityBeforeMAh: Int?, capacityAfterMAh: Int?
    var healthBeforePercent: Double?, healthAfterPercent: Double?
    var cycles: Int?

    init(date: Date = Date(), text: String = "", event: HistoryEvent? = nil, phase: CalibrationPhase? = nil, action: TaskAction? = nil,
         caughtUpOnWake: Bool? = nil, percent: Int? = nil, temperature: Double? = nil, capacityBeforeMAh: Int? = nil,
         capacityAfterMAh: Int? = nil, healthBeforePercent: Double? = nil, healthAfterPercent: Double? = nil, cycles: Int? = nil) {
        (self.date, self.text, self.event, self.phase, self.action, self.caughtUpOnWake, self.percent, self.temperature) =
            (date, text, event, phase, action, caughtUpOnWake, percent, temperature)
        (self.capacityBeforeMAh, self.capacityAfterMAh, self.healthBeforePercent, self.healthAfterPercent, self.cycles) =
            (capacityBeforeMAh, capacityAfterMAh, healthBeforePercent, healthAfterPercent, cycles)
    }

    private enum CodingKeys: String, CodingKey {
        case date, text, event, phase, action, temperature, cycles
        case caughtUpOnWake = "late", percent = "value"
        case capacityBeforeMAh = "capacityBefore", capacityAfterMAh = "capacityAfter"
        case healthBeforePercent = "healthBefore", healthAfterPercent = "healthAfter"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        date = try c.decode(Date.self, forKey: .date)
        text = try c.decode(String.self, forKey: .text)
        event = c.decodeIfKnownToThisBuild(HistoryEvent.self, forKey: .event)
        phase = c.decodeIfKnownToThisBuild(CalibrationPhase.self, forKey: .phase)
        action = c.decodeIfKnownToThisBuild(TaskAction.self, forKey: .action)
        caughtUpOnWake = c.decodeIfKnownToThisBuild(Bool.self, forKey: .caughtUpOnWake)
        percent = c.decodeIfKnownToThisBuild(Int.self, forKey: .percent)
        temperature = c.decodeIfKnownToThisBuild(Double.self, forKey: .temperature)
        capacityBeforeMAh = c.decodeIfKnownToThisBuild(Int.self, forKey: .capacityBeforeMAh)
        capacityAfterMAh = c.decodeIfKnownToThisBuild(Int.self, forKey: .capacityAfterMAh)
        healthBeforePercent = c.decodeIfKnownToThisBuild(Double.self, forKey: .healthBeforePercent)
        healthAfterPercent = c.decodeIfKnownToThisBuild(Double.self, forKey: .healthAfterPercent)
        cycles = c.decodeIfKnownToThisBuild(Int.self, forKey: .cycles)
        if event == .keepAwakeTimeUp && percent != nil { event = .keepAwakeLowBattery }
    }
}

private extension KeyedDecodingContainer {
    func decodeIfKnownToThisBuild<T: Decodable>(_ type: T.Type, forKey key: Key) -> T? {
        try? decodeIfPresent(type, forKey: key)
    }
}

struct Config: Codable, Equatable {
    var limit = 80
    var drainAboveLimitOnAdapter = false
    var idle = false
    var idleRange = 5
    var heatProtect = false
    var maxTemp = 35.0
    var led: LEDSetting = .system
    var ledBlinkDischarge = false
    var stopChargingDuringSleep = false
    var disableSleepUntilLimit = false
    var keepLimitWhenStopped = true
    var catchUpMissedTasks = false
    var tasks: [ScheduledTask] = []
    var logEnabled = true
    var logDays = logRetentionDaysDefault
    var powerInterval = PowerInterval.s5
    var keepAwakeWithLidClosed = false
    var keepAwakeMinBattery = keepAwakeMinBatteryPercentDefault

    private enum CodingKeys: String, CodingKey {
        case limit, idle, idleRange, heatProtect, maxTemp, led, ledBlinkDischarge, stopChargingDuringSleep, disableSleepUntilLimit
        case keepLimitWhenStopped, catchUpMissedTasks, tasks, logEnabled, logDays, powerInterval, keepAwakeMinBattery
        case drainAboveLimitOnAdapter = "autoDischarge", keepAwakeWithLidClosed = "keepAwakeLidClosed"
    }
}

extension Config {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let fallbackForOlderService = Config()
        limit = try c.decode(Int.self, forKey: .limit)
        drainAboveLimitOnAdapter = try c.decode(Bool.self, forKey: .drainAboveLimitOnAdapter)
        idle = try c.decode(Bool.self, forKey: .idle)
        idleRange = try c.decode(Int.self, forKey: .idleRange)
        heatProtect = try c.decode(Bool.self, forKey: .heatProtect)
        maxTemp = try c.decode(Double.self, forKey: .maxTemp)
        led = try c.decode(LEDSetting.self, forKey: .led)
        ledBlinkDischarge = try c.decode(Bool.self, forKey: .ledBlinkDischarge)
        stopChargingDuringSleep = try c.decode(Bool.self, forKey: .stopChargingDuringSleep)
        disableSleepUntilLimit = try c.decode(Bool.self, forKey: .disableSleepUntilLimit)
        keepLimitWhenStopped = try c.decode(Bool.self, forKey: .keepLimitWhenStopped)
        catchUpMissedTasks = try c.decode(Bool.self, forKey: .catchUpMissedTasks)
        tasks = try c.decode([ScheduledTask].self, forKey: .tasks)
        logEnabled = try c.decodeIfPresent(Bool.self, forKey: .logEnabled) ?? fallbackForOlderService.logEnabled
        logDays = try c.decodeIfPresent(Int.self, forKey: .logDays) ?? fallbackForOlderService.logDays
        powerInterval = try c.decodeIfPresent(PowerInterval.self, forKey: .powerInterval) ?? fallbackForOlderService.powerInterval
        keepAwakeWithLidClosed = try c.decodeIfPresent(Bool.self, forKey: .keepAwakeWithLidClosed) ?? fallbackForOlderService.keepAwakeWithLidClosed
        keepAwakeMinBattery = try c.decodeIfPresent(Int.self, forKey: .keepAwakeMinBattery) ?? fallbackForOlderService.keepAwakeMinBattery
    }
}

struct Runtime: Codable, Equatable {
    var discharge = false
    var topUp = false
    var calibration: CalibrationPhase?
    var phaseStart: Date?
    var ledOverride: LEDColor?
    var holdLevel: Int?
    var heatBlocked = false
    var isRefillingToLimit = false
    var heatSince: Date?
    var state: ChargeState = .charging
    var calibrationStartSnapshot: BatterySnapshot?
    var macOSPastLimitSince: Date?
    var noAdapterSince: Date?
    private var keepAwakeUntil: Date?
    private var paused: Bool?
    var chargingPaused: Bool {
        get { paused ?? false }
        set { paused = newValue ? true : nil }
    }
    private var pauseEnded: Bool?
    var returnsToLimitAfterPause: Bool {
        get { pauseEnded ?? false }
        set { pauseEnded = newValue ? true : nil }
    }
    var keepAwake: KeepAwake {
        get { KeepAwake(wireUntil: keepAwakeUntil) }
        set { keepAwakeUntil = newValue.wireUntil }
    }

    private enum CodingKeys: String, CodingKey {
        case discharge, topUp, calibration, phaseStart, ledOverride, holdLevel, heatBlocked, heatSince, state, keepAwakeUntil, paused, pauseEnded
        case isRefillingToLimit = "idleRecharge", calibrationStartSnapshot = "calibrationBefore", macOSPastLimitSince = "pastLimitSince"
    }
}

struct BatterySnapshot: Codable, Equatable {
    var date: Date
    var fullChargeCapacityMAh: Int?
    var nominalCapacityMAh: Int?
    var designCapacityMAh: Int?
    var cycleCount: Int?
    var temperature: Double?
    var percent: Int

    var healthPercent: Double? { percentOfDesign(fullChargeCapacityMAh) }
    var nominalHealthPercent: Double? { percentOfDesign(nominalCapacityMAh) }

    private func percentOfDesign(_ capacityMAh: Int?) -> Double? {
        guard let capacityMAh, let d = designCapacityMAh, d > 0 else { return nil }
        return percentOfDesignCapacity(capacityMAh, designCapacityMAh: d)
    }

    private enum CodingKeys: String, CodingKey {
        case date, cycleCount, temperature, percent
        case fullChargeCapacityMAh = "maxCapacity", nominalCapacityMAh = "nominalCapacity", designCapacityMAh = "designCapacity"
    }
}

struct HealthSample: Codable, Equatable {
    var date: Date
    var fullChargeCapacityMAh: Int
    var nominalCapacityMAh: Int?
    var designCapacityMAh: Int
    var cycleCount: Int?
    var fromCalibration: Bool

    var healthPercent: Double { percentOfDesignCapacity(fullChargeCapacityMAh, designCapacityMAh: max(designCapacityMAh, 1)) }
    var nominalHealthPercent: Double? {
        nominalCapacityMAh.map { percentOfDesignCapacity($0, designCapacityMAh: max(designCapacityMAh, 1)) }
    }

    private enum CodingKeys: String, CodingKey {
        case date, cycleCount
        case fullChargeCapacityMAh = "maxCapacity", nominalCapacityMAh = "nominalCapacity", designCapacityMAh = "designCapacity"
        case fromCalibration = "calibration"
    }
}

extension HealthSample {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(date: try c.decode(Date.self, forKey: .date),
                  fullChargeCapacityMAh: try c.decode(Int.self, forKey: .fullChargeCapacityMAh),
                  nominalCapacityMAh: try c.decodeIfPresent(Int.self, forKey: .nominalCapacityMAh),
                  designCapacityMAh: try c.decode(Int.self, forKey: .designCapacityMAh),
                  cycleCount: try c.decodeIfPresent(Int.self, forKey: .cycleCount),
                  fromCalibration: try c.decodeIfPresent(Bool.self, forKey: .fromCalibration) ?? false)
    }
}

private func percentOfDesignCapacity(_ capacityMAh: Int, designCapacityMAh: Int) -> Double {
    Double(capacityMAh) * 100 / Double(designCapacityMAh)
}

struct CalibrationResult: Codable, Equatable {
    var start: Date
    var end: Date
    var before: BatterySnapshot
    var after: BatterySnapshot
}

struct PortPower: Codable, Equatable {
    var deviceName: String?
    var watts: Double
    var negotiatedWatts: Double?

    private enum CodingKeys: String, CodingKey {
        case watts
        case deviceName = "name", negotiatedWatts = "maxWatts"
    }
}

struct SoCPower: Codable, Equatable {
    var cpuWatts: Double
    var gpuWatts: Double
    var aneWatts: Double
}

struct SoCPowerPoint: Codable, Equatable {
    var date: Date
    var averagePower: SoCPower
    var samplingInterval: TimeInterval?

    var effectiveSamplingInterval: TimeInterval { samplingInterval ?? assumedPowerSampleInterval }

    private enum CodingKeys: String, CodingKey {
        case date
        case averagePower = "power", samplingInterval = "interval"
    }
}

struct Status: Codable, Equatable {
    var config: Config
    var runtime: Runtime
    var percent: Int
    var hardwarePercent: Int?
    var adapter: Bool
    var temperature: Double?
    var adapterWatts: Double
    var adapterRatedWatts: Int?
    var systemWatts: Double
    var batteryChargeWatts: Double
    var batteryChargeMilliamps: Int?
    var usbCOutputPorts: [PortPower]?
    var nativeLimit: Bool
    var sleepDisabled: Bool
    var history: [HistoryEntry]
    var battery: BatterySnapshot?
    var lastCalibration: CalibrationResult?
    var systemSettingsChargeLimit: Int?
    var healthHistory: [HealthSample]?
    var socHistory: [SoCPowerPoint]?

    private enum CodingKeys: String, CodingKey {
        case config, runtime, percent, hardwarePercent, adapter, temperature, adapterWatts, adapterRatedWatts, systemWatts
        case nativeLimit, sleepDisabled, history, battery, lastCalibration, healthHistory, socHistory
        case batteryChargeWatts = "batteryWatts", batteryChargeMilliamps = "batteryAmperage", usbCOutputPorts = "ports"
        case systemSettingsChargeLimit = "appleChargeLimit"
    }
}

extension Status {
    var withoutSnapshotReadTime: Status {
        var s = self
        s.battery?.date = .distantPast
        return s
    }
}

func statusChanged(from old: Status?, to new: Status) -> Bool { old?.withoutSnapshotReadTime != new.withoutSnapshotReadTime }

func statusFetchDelay(lastFetch: Date, now: Date) -> TimeInterval {
    min(minSecondsBetweenStatusFetches, max(0, minSecondsBetweenStatusFetches - now.timeIntervalSince(lastFetch)))
}

struct BannerQueue<Kind: Hashable> {
    private var waiting: Set<Kind> = []

    var keepsPendingFetchOnWindowClose: Bool { !waiting.isEmpty }

    mutating func add(_ kind: Kind) { waiting.insert(kind) }

    mutating func takeAll() -> Set<Kind> {
        defer { waiting = [] }
        return waiting
    }
}

enum StatusFetch { case withPowerHistory, plain }

func statusFetch(windowOpen: Bool, bannerWaiting: Bool) -> StatusFetch? {
    if windowOpen { return .withPowerHistory }
    return bannerWaiting ? .plain : nil
}

enum OpenWindowChange: Equatable { case none, opened, closed, refresh }

final class OpenWindowTally {
    private(set) var counted = false
    private var gone = false

    func appeared() { gone = false }

    func disappeared() -> OpenWindowChange {
        defer { gone = true }
        return occlusion(onScreen: false)
    }

    func occlusion(onScreen: Bool) -> OpenWindowChange {
        guard !gone, onScreen != counted else { return .none }
        counted = onScreen
        return onScreen ? .opened : .closed
    }

    func becameKey() -> OpenWindowChange {
        guard !gone else { return .none }
        return counted ? .refresh : occlusion(onScreen: true)
    }
}

enum Command: Codable {
    case status(includePowerHistory: Bool? = nil)
    case setConfig(Config)
    case setLimit(Int)
    case discharge(Bool)
    case dischargeTo(Int)
    case topUp(Bool)
    case calibrate(Bool)
    case pause
    case led(LEDColor?)
    case lowPower(Bool)
    case highPower(Bool)
    case healthHistory
    case keepAwake(KeepAwakeDuration?)
    case reenableSleepIfNotWanted

    static let stopKeepAwake = Command.keepAwake(nil)

    private enum CodingKeys: String, CodingKey {
        case status, setConfig, setLimit, discharge, dischargeTo, topUp, calibrate, pause, led, lowPower, highPower, healthHistory, keepAwake
        case reenableSleepIfNotWanted = "resetSleep"
    }

    private enum StatusCodingKeys: String, CodingKey {
        case includePowerHistory = "soc"
    }
}

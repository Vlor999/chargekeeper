import ServiceManagement
import Sparkle
import SwiftUI
import UserNotifications

extension SettingsPane {
    var title: String {
        switch self {
        case .general: tr("General")
        case .charge: tr("Charge")
        case .sleep: tr("Sleep")
        case .led: tr("MagSafe LED")
        case .schedule: tr("Schedule")
        case .battery: tr("Battery")
        case .diagnostic: tr("Diagnostic")
        }
    }

    var icon: String {
        switch self {
        case .general: "gearshape.fill"
        case .charge: "bolt.fill"
        case .sleep: "moon.fill"
        case .led: "lightbulb.fill"
        case .schedule: "calendar"
        case .battery: "battery.100percent"
        case .diagnostic: "stethoscope"
        }
    }

    var color: Color {
        switch self {
        case .general: .gray
        case .charge: .orange
        case .sleep: .indigo
        case .led: .teal
        case .schedule: .red
        case .battery: .green
        case .diagnostic: .blue
        }
    }
}

struct SettingsView: View {
    let unobservedModel: AppModel
    @AppStorage("settingsPane") private var pane = SettingsPane.general
    @State private var query = ""
    @State private var target: SettingsRowID?

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            sidebar
                .searchable(text: $query, placement: .sidebar, prompt: Text(tr("Search")))
                .onSubmit(of: .search) { target = searchSettings(query).first?.id }
                .onChange(of: query) { _, q in if let t = target, !searchSettings(q).contains(where: { $0.id == t }) { target = nil } }
                .onChange(of: target) { _, id in if let e = settingsIndex.first(where: { $0.id == id }) { pane = e.pane } }
                .navigationSplitViewColumnWidth(180)
                .toolbar(removing: .sidebarToggle)
        } detail: {
            SettingsPaneView(pane: pane, target: target)
                .id(pane)
                .environment(\.pickedSearchResultID, target)
                .navigationTitle(pane.title)
        }
        .frame(width: 720, height: 480)
        .onAppear { NSApp.activate(ignoringOtherApps: true) }
        .countedWhileOnScreen(in: unobservedModel)
    }

    @ViewBuilder var sidebar: some View {
        if query.isEmpty {
            List(selection: Binding(get: { pane }, set: { if let p = $0 { pane = p } })) {
                ForEach(SettingsPane.allCases) { p in
                    Label {
                        Text(p.title)
                    } icon: {
                        Image(systemName: p.icon)
                            .resizable().scaledToFit()
                            .fontWeight(.semibold)
                            .foregroundStyle(.white)
                            .frame(width: 13, height: 13)
                            .frame(width: 20, height: 20)
                            .background(p.color.gradient, in: RoundedRectangle(cornerRadius: 5))
                            .accessibilityHidden(true)
                    }
                    .tag(p)
                }
            }
        } else {
            let results = searchSettings(query)
            List(selection: $target) {
                ForEach(results) { e in
                    VStack(alignment: .leading) {
                        Text(tr(e.label))
                        Text(e.pane.title).font(.caption).foregroundStyle(.secondary)
                    }
                    .tag(e.id)
                }
            }
            .overlay { if results.isEmpty { Text(tr("No results")).foregroundStyle(.secondary) } }
        }
    }
}

struct SettingsPaneView: View {
    @EnvironmentObject var m: AppModel
    let pane: SettingsPane
    let target: SettingsRowID?

    var body: some View {
        ScrollViewReader { proxy in
            content.onChange(of: target, initial: true) { _, id in
                if let id { scrollOnceRowsAreLaidOut(proxy, to: id) }
            }
        }
    }

    private func scrollOnceRowsAreLaidOut(_ proxy: ScrollViewProxy, to id: SettingsRowID) {
        DispatchQueue.main.async { proxy.scrollTo(id, anchor: .center) }
    }

    @ViewBuilder var content: some View {
        switch pane {
        case .general: general
        case .charge: charge
        case .sleep: sleep
        case .led: led
        case .schedule: ScheduleView()
        case .battery: BatteryView()
        case .diagnostic: DiagnosticView()
        }
    }

    @AppStorage(languageKey) private var language = AppLanguage.system

    var general: some View {
        Form {
            Picker(tr("Language"), selection: $language) {
                Text(tr("System")).tag(AppLanguage.system)
                Text("English").tag(AppLanguage.en)
                Text("Français").tag(AppLanguage.fr)
            }
            .searchResultAnchor(.language)
            Toggle(tr("Open at login"), isOn: Binding(
                get: { SMAppService.mainApp.status == .enabled },
                set: { on in try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister() }))
                .searchResultAnchor(.openAtLogin)
            Section {
                ForEach(NoticeKind.allCases) { NoticeToggle(kind: $0) }
            } header: {
                Text(tr("Notifications")).searchResultAnchor(.notifications)
            } footer: {
                Text(tr("Shown only while ChargeKeeper is running. Allow ChargeKeeper in System Settings > Notifications."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section(tr("Updates")) {
                let u = m.updater.updater
                Toggle(tr("Install updates automatically"), isOn: Binding(
                    get: { u.automaticallyChecksForUpdates && u.automaticallyDownloadsUpdates },
                    set: { u.automaticallyChecksForUpdates = $0; u.automaticallyDownloadsUpdates = $0 }))
                    .searchResultAnchor(.autoUpdate)
                HStack {
                    VStack(alignment: .leading) {
                        Text(tr("Version %@", Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"))
                        Text(u.lastUpdateCheckDate.map { tr("Last check: %@", dateTime($0)) } ?? tr("Never checked"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(tr("Check for Updates…")) { m.updater.checkForUpdates(nil) }
                }
                .searchResultAnchor(.version)
            }
            Section(tr("About")) {
                HStack {
                    VStack(alignment: .leading) {
                        Text(tr("Support ChargeKeeper"))
                        Text(tr("Free and ad-free. A coffee helps keep it going."))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        NSWorkspace.shared.open(buyMeACoffeeURL)
                    } label: {
                        Label(tr("Buy me a coffee"), systemImage: "cup.and.saucer")
                    }
                }
                .searchResultAnchor(.support)
                HStack {
                    VStack(alignment: .leading) {
                        Text(tr("Send feedback"))
                        Text(tr("An idea, a question, a bug? Opens a prefilled GitHub discussion, to write and post in your browser."))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        NSWorkspace.shared.open(feedbackURL())
                    } label: {
                        Label(tr("Give feedback"), systemImage: "bubble.left")
                    }
                }
                .searchResultAnchor(.feedback)
                linksTitledAboveGrid
                    .searchResultAnchor(.links)
                Text(tr("Provided as is, without warranty (MIT License). ChargeKeeper uses undocumented macOS interfaces that may change: use it at your own risk. Independent project, not affiliated with or endorsed by Apple."))
                    .font(.caption).foregroundStyle(.secondary)
                    .searchResultAnchor(.about)
            }
            Section {
                Button(tr("Quit ChargeKeeper")) { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
                    .searchResultAnchor(.quit)
            }
        }
        .formStyle(.grouped)
    }

    var linksTitledAboveGrid: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(tr("Links"))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), alignment: .leading)], alignment: .leading, spacing: 4) {
                Link(tr("Source code"), destination: repoURL)
                Link(tr("Download page"), destination: landingPageURL)
                Button(tr("Report an issue")) { NSWorkspace.shared.open(bugReportURL(config: m.status?.config)) }
                    .buttonStyle(.link)
                Link(tr("Privacy"), destination: privacyURL)
                Link(tr("Third-party licenses"), destination: thirdPartyNoticesURL)
            }
        }
    }

    var charge: some View {
        Form {
            Section(tr("macOS battery settings")) {
                if let s = m.status, let l = s.systemSettingsChargeLimit, l < s.config.limit {
                    Label(tr("Apple's Charge Limit is set to %@ %% in System Settings. Set it to 100 %% to let ChargeKeeper manage charging.", number(Double(l))),
                          systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
                HStack {
                    Text(tr("Turn off Optimized Battery Charging in System Settings > Battery: it can conflict with ChargeKeeper's limit."))
                        .font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button(tr("Open Battery Settings")) {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Battery-Settings.extension")!)
                    }
                }
                .searchResultAnchor(.macOSBattery)
            }
            Section(tr("Discharge")) {
                Toggle(tr("Automatic discharge"), isOn: m.config(\.drainAboveLimitOnAdapter)).searchResultAnchor(.autoDischarge)
                Text(tr("Above the limit, the battery drains down to the limit even when plugged in. Paused during calibration."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section(tr("Idle range")) {
                Toggle(tr("Recharge only below the idle range"), isOn: m.config(\.idle)).searchResultAnchor(.idle)
                Stepper(tr("Range: %d %%", m.config(\.idleRange).wrappedValue), value: m.config(\.idleRange), in: 1...30)
            }
            Section(tr("Heat protection")) {
                Toggle(tr("Stop charging when the battery is too hot"), isOn: m.config(\.heatProtect)).searchResultAnchor(.heat)
                Stepper(tr("Max temp: %.0f °C", m.config(\.maxTemp).wrappedValue), value: m.config(\.maxTemp), in: 25...50, step: 1)
            }
            Section(tr("Shutdown")) {
                Toggle(tr("Keep the limit when the service stops"), isOn: m.config(\.keepLimitWhenStopped)).searchResultAnchor(.keepLimit)
                Text(tr("The system service applies the limit for every user account. This keeps it active if the service stops."))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    var sleep: some View {
        Form {
            if m.sleepDisabledWithoutReason { UnexplainedSleepDisabledWarning() }
            Toggle(tr("Freeze the charge level during sleep"), isOn: m.config(\.stopChargingDuringSleep)).searchResultAnchor(.sleepFreeze)
            Toggle(tr("Prevent sleep until the limit is reached"), isOn: m.config(\.disableSleepUntilLimit)).searchResultAnchor(.sleepPrevent)
            Text(tr("Sleep is also prevented while discharging on the adapter (clamshell mode)."))
                .font(.caption).foregroundStyle(.secondary)
            Section(tr("Keep awake")) {
                Toggle(tr("Even with the lid closed"), isOn: m.config(\.keepAwakeWithLidClosed)).searchResultAnchor(.keepAwakeLid)
                Stepper(value: m.config(\.keepAwakeMinBattery), in: keepAwakeMinBatteryPercentRange, step: 5) {
                    LabeledContent(tr("Turn off on battery below"), value: "\(m.config(\.keepAwakeMinBattery).wrappedValue) %")
                }
                    .searchResultAnchor(.keepAwakeBattery)
                Text(tr("Keep awake is turned on from the menu. It prevents idle sleep; the display can still turn off."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section(tr("macOS energy mode")) {
                HStack {
                    Button(tr("Low Power Mode: on")) { m.run(.lowPower(true)) }
                    Button(tr("off")) { m.run(.lowPower(false)) }
                }
                .searchResultAnchor(.energyMode)
                HStack {
                    Button(tr("Performance mode: on")) { m.run(.highPower(true)) }
                    Button(tr("off")) { m.run(.highPower(false)) }
                }
            }
        }
        .formStyle(.grouped)
    }

    var led: some View {
        Form {
            Picker(tr("MagSafe LED"), selection: m.config(\.led)) {
                Text(tr("System control")).tag(LEDSetting.system)
                Text(tr("Color by charge state")).tag(LEDSetting.indicate)
                Text(tr("Always off")).tag(LEDSetting.alwaysOff)
            }
            .searchResultAnchor(.led)
            Toggle(tr("Blinking orange while discharging"), isOn: m.config(\.ledBlinkDischarge)).searchResultAnchor(.ledBlink)
            Text(tr("Green: limit reached · Orange: charging or discharging toward the limit."))
                .font(.caption).foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
    }
}

struct NoticeToggle: View {
    let kind: NoticeKind
    @AppStorage private var on: Bool

    init(kind: NoticeKind) {
        self.kind = kind
        _on = AppStorage(wrappedValue: kind.defaultOn, kind.key)
    }

    var body: some View {
        Toggle(kind.label, isOn: $on)
            .onChange(of: on) { _, v in
                if v { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in } }
            }
    }
}

extension TaskAction {
    var label: String { tr(englishTitle) }
}

extension HistoryEntry {
    var symbol: (name: String, color: Color) {
        let e = parsedLegacyHistory(self)
        switch e.event {
        case nil: return ("clock", .secondary)
        case .calibrationStarted: return ("play.circle.fill", .orange)
        case .calibrationStopped: return ("stop.circle.fill", .secondary)
        case .calibrationEnded: return ("checkmark.circle.fill", .orange)
        case .calibrationDone: return ("checkmark.seal.fill", .green)
        case .calibrationPhase:
            switch e.phase {
            case .chargeFull?, .rechargeFull?: return ("battery.100percent.bolt", .orange)
            case .dischargeTo10?: return ("battery.25percent", .orange)
            case .hold?: return ("hourglass", .orange)
            case .returnToLimit?, nil: return ("arrow.down.to.line", .orange)
            }
        case .taskRun: return ("calendar", .red)
        case .taskSkipped: return ("calendar.badge.exclamationmark", .secondary)
        case .limitChanged: return ("slider.horizontal.3", .blue)
        case .heatProtect: return ("thermometer.high", .red)
        case .calibrationNeedsAdapter: return ("powerplug.fill", .red)
        case .chargedPastLimit: return ("battery.100percent.bolt", .secondary)
        case .keepAwakeTimeUp, .keepAwakeLowBattery: return ("cup.and.saucer", .secondary)
        case .keepAwakeFailed: return ("exclamationmark.triangle", .red)
        }
    }
}

extension Repeat {
    var label: String {
        switch self {
        case .never: tr("Never")
        case .daily: tr("Daily")
        case .weekdays: tr("Weekdays")
        case .weekly: tr("Weekly")
        case .biweekly: tr("Every 2 weeks")
        case .monthly: tr("Monthly")
        case .yearly: tr("Yearly")
        }
    }
}

struct ScheduleView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        let tasks = m.config(\.tasks)
        Form {
            Section {
                ForEach(tasks.wrappedValue) { t in
                    if let i = tasks.wrappedValue.firstIndex(of: t) { TaskRow(task: tasks[i]) { tasks.wrappedValue.remove(at: i) } }
                }
                HStack {
                    Button(tr("+ Task")) { tasks.wrappedValue.append(ScheduledTask(action: .setLimit, repeatRule: .daily, start: nextNine())) }
                    Button(tr("Monthly calibration")) { tasks.wrappedValue.append(ScheduledTask(action: .calibrate, repeatRule: .monthly, start: nextNine())) }
                    Button(tr("Calibration every 2 weeks")) { tasks.wrappedValue.append(ScheduledTask(action: .calibrate, repeatRule: .biweekly, start: nextNine())) }
                }
                .searchResultAnchor(.tasks)
                Toggle(tr("Run missed tasks on wake"), isOn: m.config(\.catchUpMissedTasks)).searchResultAnchor(.catchUp)
            }
            Section {
                ForEach(m.status?.history ?? [], id: \.self) { h in
                    HStack(alignment: .firstTextBaseline) {
                        Image(systemName: h.symbol.name).foregroundStyle(h.symbol.color).frame(width: 18)
                        Text(localizedHistory(h))
                        Spacer()
                        Text(h.date, format: .dateTime.day().month(.abbreviated).hour().minute())
                            .foregroundStyle(.secondary).monospacedDigit()
                    }
                }
            } header: {
                Text(tr("History")).searchResultAnchor(.history)
            }
        }
        .formStyle(.grouped)
    }

    func nextNine() -> Date {
        Calendar.current.nextDate(after: Date(), matching: DateComponents(hour: 9, minute: 0), matchingPolicy: .nextTime) ?? Date()
    }
}

struct BatteryView: View {
    @EnvironmentObject var m: AppModel
    @State private var series = HealthSeries.unavailable
    @State private var fetched = false
    @State private var fetchedCalibration: Date?

    var body: some View {
        Form {
            if let b = m.status?.battery {
                if fetched { HealthChartSection(series: series) }
                Section(tr("Battery health")) {
                    row(tr("Health"), percent(b.healthPercent)).searchResultAnchor(.health)
                    row(tr("Health (nominal)"), percent(b.nominalHealthPercent))
                    row(tr("Full charge capacity"), mAh(b.fullChargeCapacityMAh))
                    row(tr("Nominal capacity"), mAh(b.nominalCapacityMAh))
                    row(tr("Design capacity"), mAh(b.designCapacityMAh))
                    row(tr("Cycle count"), b.cycleCount.map(String.init) ?? "--")
                }
            }
            if let c = m.status?.lastCalibration {
                Section(tr("Last calibration")) {
                    row(tr("Date"), dateTime(c.end)).searchResultAnchor(.lastCalibration)
                    row(tr("Duration"), duration(c.end.timeIntervalSince(c.start)))
                    row(tr("Capacity"), "\(mAh(c.before.fullChargeCapacityMAh)) → \(mAh(c.after.fullChargeCapacityMAh))")
                    row(tr("Health"), "\(percent(c.before.healthPercent)) → \(percent(c.after.healthPercent))")
                    row(tr("Health (nominal)"), "\(percent(c.before.nominalHealthPercent)) → \(percent(c.after.nominalHealthPercent))")
                    row(tr("Cycle count"), "\(c.before.cycleCount.map(String.init) ?? "--") → \(c.after.cycleCount.map(String.init) ?? "--")")
                    row(tr("Design capacity"), mAh(c.after.designCapacityMAh))
                    row(tr("Temperature"), celsius(c.after.temperature))
                }
            }
            if m.status?.battery == nil && m.status?.lastCalibration == nil {
                Text(m.status == nil ? tr("Waiting for the ChargeKeeper service…") : tr("Battery data unavailable."))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear(perform: loadHealthSeries)
        .onChange(of: m.status?.battery != nil) { _, has in if has && !fetched { loadHealthSeries() } }
        .onChange(of: m.status?.lastCalibration?.end) { _, end in if fetched, end != nil, end != fetchedCalibration { loadHealthSeries() } }
    }

    func loadHealthSeries() {
        guard m.status?.battery != nil else { return }
        series = m.fetchHealthSeries()
        fetched = true
        fetchedCalibration = m.status?.lastCalibration?.end
    }

    func row(_ label: String, _ value: String) -> some View {
        LabeledContent(label) { Text(value).monospacedDigit() }
    }

    func mAh(_ v: Int?) -> String { v.map { "\($0) mAh" } ?? "--" }
    func percent(_ v: Double?) -> String { v.map { number($0, decimals: 1) + " %" } ?? "--" }
    func duration(_ s: TimeInterval) -> String { tr("%d h %02d min", Int(s) / 3600, Int(s) % 3600 / 60) }
}

struct TaskRow: View {
    @Binding var task: ScheduledTask
    let delete: () -> Void

    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Picker(tr("Action"), selection: $task.action) { ForEach(TaskAction.allCases, id: \.self) { Text($0.label).tag($0) } }
                Toggle("", isOn: $task.enabled).toggleStyle(.switch)
                Button(role: .destructive, action: delete) { Image(systemName: "trash") }.buttonStyle(.borderless)
            }
            HStack {
                Picker(tr("Repeat"), selection: $task.repeatRule) { ForEach(Repeat.allCases, id: \.self) { Text($0.label).tag($0) } }
                DatePicker("", selection: $task.start).labelsHidden()
            }
            if task.action == .setLimit || task.action == .dischargeTo {
                Stepper(tr("Value: %d %%", task.value), value: $task.value, in: chargeLimitPercentRange)
            }
        }
    }
}

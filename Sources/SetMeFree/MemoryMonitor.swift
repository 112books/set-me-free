import AppKit
import Observation

@MainActor
@Observable
final class MemoryMonitor {
    static let shared = MemoryMonitor()

    private(set) var stats: MemoryStats?
    private(set) var topApps: [AppUsage] = []
    private(set) var isPurging = false
    private(set) var lastResult: String?
    /// PIDs we asked to quit and are still running.
    private(set) var quitting: Set<pid_t> = []

    private(set) var launchAtLogin: Bool = Preferences.launchAtLogin
    private(set) var isUpdatingLogin = false

    func setLaunchAtLogin(_ enabled: Bool) {
        guard !isUpdatingLogin else { return }
        isUpdatingLogin = true
        launchAtLogin = enabled // optimistic, so the checkbox reacts immediately
        Task {
            self.launchAtLogin = await Preferences.setLaunchAtLogin(enabled)
            self.isUpdatingLogin = false
        }
    }
    var notifyOnPressure: Bool = Preferences.notifyOnPressure {
        didSet { Preferences.notifyOnPressure = notifyOnPressure }
    }
    private var lastNotified: Date = .distantPast
    private var lastPressure: Pressure = .normal

    private var statsTimer: Timer?
    private var appsTimer: Timer?

    init() {
        if Preferences.notifyOnPressure { Preferences.requestNotificationPermission() }
        refreshStats()
        statsTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refreshStats() }
        }
    }

    // MARK: Stats

    func refreshStats() {
        stats = MemoryReader.read()
        checkPressure()
    }

    /// Notifies when pressure rises to warning/critical; at most once every 10 minutes.
    private func checkPressure() {
        guard let p = stats?.pressure else { return }
        defer { lastPressure = p }
        guard notifyOnPressure, p.rawValue > lastPressure.rawValue, p != .normal,
              Date().timeIntervalSince(lastNotified) > 600 else { return }
        lastNotified = Date()
        let top = topApps.first.map { " El que més gasta ara: \($0.name) (\(Format.gb($0.bytes)))." } ?? ""
        Preferences.notify(
            title: p == .critical ? "Memòria en estat crític" : "La memòria està sota pressió",
            body: "Tanca algun programa o purga la memòria des de Set Me Free.\(top)")
    }

    // MARK: Top apps (only while the panel is visible)

    func panelAppeared() {
        refreshApps()
        appsTimer?.invalidate()
        appsTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refreshApps() }
        }
    }

    func panelDisappeared() {
        appsTimer?.invalidate()
        appsTimer = nil
    }

    private var isSampling = false

    func refreshApps() {
        guard !isSampling else { return }
        isSampling = true
        Task {
            let samples = await Task.detached(priority: .utility) { ProcessReader.sample() }.value
            self.topApps = ProcessReader.topApps(from: samples)
            self.quitting = self.quitting.filter { NSRunningApplication(processIdentifier: $0) != nil }
            self.isSampling = false
        }
    }

    // MARK: Actions

    func quit(_ app: AppUsage) {
        guard app.closable, let pid = app.mainPID else { return }
        if AppTerminator.confirmAndQuit(pid: pid) {
            quitting.insert(pid)
            Task {
                try? await Task.sleep(for: .seconds(1))
                self.refreshApps()
            }
        }
    }

    func purge() {
        guard !isPurging else { return }
        isPurging = true
        lastResult = nil
        let before = MemoryReader.read()
        Task {
            let outcome = await Task.detached(priority: .userInitiated) { Purger.purge() }.value
            let after = MemoryReader.read()
            self.stats = after
            switch outcome {
            case .success:
                let gained = Int64(after?.free ?? 0) - Int64(before?.free ?? 0)
                self.lastResult = gained > 0
                    ? "Alliberats \(Format.gb(UInt64(gained)))"
                    : "Res a alliberar"
            case .cancelled:
                self.lastResult = "Cancel·lat"
            case .failed(let msg):
                self.lastResult = "Error: \(msg.isEmpty ? "desconegut" : msg)"
            }
            self.isPurging = false
        }
    }
}

enum Format {
    static func gb(_ bytes: UInt64) -> String {
        let gb = Double(bytes) / 1_073_741_824
        return String(format: "%.1f GB", locale: Locale(identifier: "ca_ES"), gb)
    }

    static func gbNumber(_ bytes: UInt64) -> String {
        String(format: "%.1f", locale: Locale(identifier: "ca_ES"), Double(bytes) / 1_073_741_824)
    }
}

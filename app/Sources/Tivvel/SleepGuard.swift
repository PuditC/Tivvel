import Foundation
import IOKit
import IOKit.ps
import IOKit.pwr_mgt
import TivvelCore

final class SleepGuard {
    private var assertion: UInt32 = 0; private(set) var preventing = false; private(set) var helperMissing = false; private(set) var stoppedReason: String?
    private var timer: Timer?; var onChange: (() -> Void)?
    // disablesleep can fail (e.g. before the sudoers helper is installed); keep retrying while we mean to prevent sleep
    private var lidSleepBlocked = false; private var lastRetry = Date.distantPast
    init() { release(); installWatchdog(); timer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in self?.update() } }
    deinit { timer?.invalidate() }
    func update(tracker: SessionTracker? = nil) {
        guard let tracker else { return }; let power = powerReading(); let should = SleepPolicy.shouldPreventSleep(enabled: UserDefaults.standard.object(forKey: "sleepEnabled") as? Bool ?? true, isBusy: tracker.isBusy, lastBusyAt: tracker.lastBusyAt, now: Date(), grace: 60, power: power)
        stoppedReason = power.thermal >= .serious ? "ร้อนเกิน" : (power.onBattery && (power.batteryPercent ?? 100) < 20 ? "แบตต่ำ" : nil)
        if should != preventing { should ? prevent() : release() }
        if preventing && !lidSleepBlocked && Date().timeIntervalSince(lastRetry) > 10 { lastRetry = Date(); lidSleepBlocked = runPMSet("1") }
        if preventing { heartbeat() }; onChange?()
    }
    private func powerReading() -> PowerReading {
        var onBattery = false, percent: Int?; if let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(), let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] { for source in list { if let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any], (d[kIOPSPowerSourceStateKey] as? String) == kIOPSBatteryPowerValue { onBattery = true; percent = d[kIOPSCurrentCapacityKey] as? Int } } }
        let thermal: ThermalLevel = [.nominal, .fair, .serious, .critical][min(ProcessInfo.processInfo.thermalState.rawValue, 3)]; return PowerReading(onBattery: onBattery, batteryPercent: percent, thermal: thermal)
    }
    private func prevent() { preventing = true; lastRetry = Date(); lidSleepBlocked = runPMSet("1"); IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleSystemSleep as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn), "Tivvel busy" as CFString, &assertion); heartbeat() }
    func release() { if assertion != 0 { IOPMAssertionRelease(assertion); assertion = 0 }; runPMSet("0"); lidSleepBlocked = false; preventing = false }
    @discardableResult private func runPMSet(_ value: String) -> Bool { let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/sudo"); p.arguments = ["-n", "/usr/bin/pmset", "-a", "disablesleep", value]; do { try p.run(); p.waitUntilExit(); helperMissing = p.terminationStatus != 0 } catch { helperMissing = true }; return !helperMissing }
    private func heartbeat() { let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Tivvel/heartbeat"); try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true); try? Data("\(Date().timeIntervalSince1970)".utf8).write(to: url) }
    private func installWatchdog() {
        guard let script = Bundle.main.url(forResource: "sleep-watchdog", withExtension: "sh", subdirectory: "scripts") else { return }
        let files = FileManager.default
        let directory = files.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents")
        let domain = "gui/\(getuid())"
        let label = "com.crafnia.tivvel.watchdog"
        let agent = directory.appendingPathComponent(label + ".plist")
        let plist: [String: Any] = ["Label": label, "ProgramArguments": ["/bin/sh", script.path], "StartInterval": 60]
        do {
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try files.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: agent, options: .atomic)
            // Reload on launch in case the user moved the app bundle.
            try launchctl(["bootout", domain + "/" + label])
            guard try launchctl(["bootstrap", domain, agent.path]) == 0 else {
                NSLog("Tivvel could not load its sleep watchdog")
                return
            }
            let oldLabel = "com.pudit.deskpet.watchdog"
            try launchctl(["bootout", domain + "/" + oldLabel])
            let oldAgent = directory.appendingPathComponent(oldLabel + ".plist")
            if files.fileExists(atPath: oldAgent.path) { try files.removeItem(at: oldAgent) }
        } catch {
            NSLog("Tivvel watchdog: %@", error.localizedDescription)
        }
    }

    @discardableResult
    private func launchctl(_ arguments: [String]) throws -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = arguments
        try process.run()
        process.waitUntilExit()
        return process.terminationStatus
    }
}

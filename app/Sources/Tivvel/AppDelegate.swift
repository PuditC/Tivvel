import AppKit
import WebKit
import UserNotifications
import TivvelCore

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    private let selfTest: Bool; private let tracker = SessionTracker(); private var server: HookServer?; private var pet: PetWindow?; private var sleep: SleepGuard?; private var menu: StatusMenu?; private var tick: Timer?; private var settings: SettingsController?; private var pendingInputs = Set<String>(); private var restoreHidden = false
    init(selfTest: Bool) { self.selfTest = selfTest }
    func applicationDidFinishLaunching(_ notification: Notification) {
        if selfTest { runSelfTest(); return }
        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: "didShowWelcome"), let previous = defaults.persistentDomain(forName: "com.pudit.deskpet") {
            for key in ["sleepEnabled", "soundEnabled", "outfit", "language", "petSize", "petOrigin"] where defaults.object(forKey: key) == nil {
                if let value = previous[key] { defaults.set(value, forKey: key) }
            }
        }
        UNUserNotificationCenter.current().delegate = self
        let pet = PetWindow(); let sleep = SleepGuard(); let menu = StatusMenu(tracker: tracker, pet: pet, sleep: sleep); self.pet = pet; self.sleep = sleep; self.menu = menu; pet.menuProvider = { [weak menu] in menu?.contextMenu() ?? NSMenu() }
        let settings = SettingsController(tracker: tracker, pet: pet, sleep: sleep); self.settings = settings; settings.changed = { [weak self] in self?.menu?.rebuild() }; menu.showSettings = { [weak settings] in settings?.show() }
        pet.clickHandler = { [weak self] in self?.focusTarget() }
        let server = HookServer(tracker: tracker); server.onChange = { [weak self] snapshot in self?.handle(snapshot) }; self.server = server
        do { try server.start() } catch { NSAlert(error: error).runModal() }; tick = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.server?.tick(); self?.sleep?.update(tracker: self?.tracker) }
        if !UserDefaults.standard.bool(forKey: "didShowWelcome") { UserDefaults.standard.set(true, forKey: "didShowWelcome"); settings.show() }
    }
    func applicationWillTerminate(_ notification: Notification) { tick?.invalidate(); server?.stop(); sleep?.release() }
    private func runSelfTest() {
        // The gate deliberately has no SleepGuard or visible NSPanel.
        let server = HookServer(tracker: tracker, port: 47999); self.server = server   // keep it alive: a released server leaves the port open but answers nobody
        do { try server.start() } catch { fail("server: \(error)"); return }
        let hook = Data("{\"hook_event_name\":\"UserPromptSubmit\",\"session_id\":\"self\",\"cwd\":\"/tmp/p\"}".utf8)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { self.request("POST", "/hook", body: hook) { data, response in
            guard (response as? HTTPURLResponse)?.statusCode == 200, data?.isEmpty == true else { self.fail("hook reply"); return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                guard self.tracker.snapshot.state == .thinking else { self.fail("thinking state"); return }
                self.request("POST", "/hook", body: Data("{\"hook_event_name\":\"PermissionRequest\",\"session_id\":\"context\",\"cwd\":\"/tmp/c\"}".utf8), headers: ["X-Tivvel-PID":"123", "X-Tivvel-Bundle":"com.apple.Terminal", "X-Tivvel-TTY":"ttys001"]) { _, _ in
                    guard let target = self.tracker.focusTarget(), target.sessionId == "context", target.context?.pid == 123, target.context?.tty == "ttys001" else { self.fail("context target"); return }
                self.request("POST", "/hook", body: Data("{\"hook_event_name\":\"Stop\",\"session_id\":\"self\"}".utf8)) { _, _ in
                    self.request("GET", "/status") { d, _ in
                        guard String(data: d ?? Data(), encoding: .utf8)?.contains("done") == true else { self.fail("status"); return }
                        self.request("POST", "/hook", body: Data("garbage".utf8)) { _, bad in
                            guard (bad as? HTTPURLResponse)?.statusCode == 400 else { self.fail("bad JSON"); return }
                            self.request("GET", "/status") { again, _ in
                                guard String(data: again ?? Data(), encoding: .utf8)?.contains("done") == true else { self.fail("server after bad JSON"); return }
                                print("hook server OK"); self.testWeb()
                            }
                        }
                    }
                }
            }
        } } }
    }
    private func testWeb() { let config = WKWebViewConfiguration(); config.setURLSchemeHandler(PetSchemeHandler(), forURLScheme: "tivvel"); let web = WKWebView(frame: .zero, configuration: config); web.load(URLRequest(url: URL(string: "tivvel://app/pet.html?size=200&outfit=auto")!)); DispatchQueue.main.asyncAfter(deadline: .now()+3) { web.evaluateJavaScript("typeof window.pet.setState") { value, error in guard error == nil, (value as? String) == "function" else { self.fail("web page"); return }; web.evaluateJavaScript("window.pet.setState('input'); window.pet.state") { v, _ in guard (v as? String) == "input" else { self.fail("pet state"); return }; print("pet page OK"); web.evaluateJavaScript("[window.pet.hitTest(100, 130), window.pet.hitTest(3, 3)].join()") { h, _ in guard (h as? String) == "true,false" else { self.fail("click-through hit test: \(String(describing: h))"); return }; print("click-through OK"); self.testCore() } } } } }
    private func testCore() {
        let files = FileManager.default
        let directory = files.temporaryDirectory.appendingPathComponent("tivvel-self-\(UUID().uuidString)")
        let settings = directory.appendingPathComponent("settings.json")
        do {
            try files.createDirectory(at: directory, withIntermediateDirectories: true)
            defer { try? files.removeItem(at: directory) }
            try HooksInstaller.install(settingsURL: settings, port: 47999)
            let result = try HooksInstaller.uninstall(settingsURL: settings, port: 47999)
            guard result.removed == HooksInstaller.events.count else { fail("hook removal"); return }
            print("hooks installer OK")
            guard !SleepPolicy.shouldPreventSleep(enabled: true, isBusy: true, lastBusyAt: nil, now: Date(), grace: 60, power: PowerReading(onBattery: false, batteryPercent: nil, thermal: .serious)) else { fail("sleep policy"); return }
            print("sleep policy OK")
            print("SELFTEST OK")
            NSApp.terminate(nil)
        } catch { fail("installer: \(error)") }
    }
    private func request(_ method: String, _ path: String, body: Data? = nil, headers: [String: String] = [:], completion: @escaping (Data?, URLResponse?) -> Void) { var r = URLRequest(url: URL(string: "http://127.0.0.1:47999\(path)")!); r.httpMethod = method; r.httpBody = body; if let body { r.setValue("\(body.count)", forHTTPHeaderField: "Content-Length") }; headers.forEach { r.setValue($0.value, forHTTPHeaderField: $0.key) }; URLSession.shared.dataTask(with: r) { d, response, _ in DispatchQueue.main.async { completion(d, response) } }.resume() }
    private func fail(_ reason: String) { print("SELFTEST FAILED: \(reason)"); NSApp.terminate(nil) }

    private func handle(_ snapshot: Snapshot) {
        pet?.set(snapshot: snapshot); sleep?.update(tracker: tracker); menu?.rebuild()
        let inputs = tracker.inputSessionIds; let new = inputs.subtracting(pendingInputs); pendingInputs = inputs
        guard !new.isEmpty else { if inputs.isEmpty && restoreHidden { pet?.panel.orderOut(nil); restoreHidden = false }; return }
        if pet?.panel.isVisible == false { restoreHidden = true; pet?.panel.orderFrontRegardless() }
        if UserDefaults.standard.object(forKey: "soundEnabled") as? Bool ?? true { NSSound(named: "Glass")?.play() }
        guard let target = tracker.focusTarget() else { return }
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
            let content = UNMutableNotificationContent(); content.title = L("question"); content.body = target.project ?? "Claude Code"; content.userInfo = ["session": target.sessionId]
            UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "tivvel-question-\(target.sessionId)", content: content, trigger: nil))
        }
    }

    private func focusTarget() {
        guard let target = tracker.focusTarget() else { return }; let context = target.context
        if context?.bundleID == "com.apple.Terminal", let tty = context?.tty, !tty.isEmpty { runAppleScript("tell application \"Terminal\"\nrepeat with w in windows\nrepeat with t in tabs of w\nif tty of t is \"/dev/\(tty.trimmingCharacters(in: .whitespaces))\" then\nset selected tab of w to t\nset index of w to 1\nactivate\nreturn\nend if\nend repeat\nend repeat\nactivate\nend tell") }
        else if context?.bundleID == "com.googlecode.iterm2", let raw = context?.itermSessionID { let id = raw.split(separator: ":").last.map(String.init) ?? raw; runAppleScript("tell application id \"com.googlecode.iterm2\"\nrepeat with w in windows\nrepeat with t in tabs of w\nrepeat with s in sessions of t\nif unique id of s is \"\(id)\" then\nselect t\nselect s\nset index of w to 1\nactivate\nreturn\nend if\nend repeat\nend repeat\nend repeat\nactivate\nend tell") }
        else if let bundle = context?.bundleID, let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundle).first { app.activate(options: [.activateIgnoringOtherApps]) }
        else if let pid = context?.pid { activateParent(of: pid_t(pid)) }
        if tracker.snapshot.state == .done { tracker.markSeen(sessionId: target.sessionId); handle(tracker.snapshot) }
    }
    private func runAppleScript(_ source: String) { var error: NSDictionary?; NSAppleScript(source: source)?.executeAndReturnError(&error) }
    private func activateParent(of pid: pid_t) { var current = pid; while current > 1 { if let app = NSRunningApplication(processIdentifier: current), app.activationPolicy == .regular { app.activate(options: [.activateIgnoringOtherApps]); return }; var info = proc_bsdinfo(); if proc_pidinfo(current, PROC_PIDTBSDINFO, 0, &info, Int32(MemoryLayout<proc_bsdinfo>.size)) <= 0 { return }; current = pid_t(info.pbi_ppid) } }
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse, withCompletionHandler completionHandler: @escaping () -> Void) { DispatchQueue.main.async { self.focusTarget(); completionHandler() } }
}

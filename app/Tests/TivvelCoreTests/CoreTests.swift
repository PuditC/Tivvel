// Spec for TivvelCore, written as tests. The implementation in Sources/TivvelCore must make all of these pass.
import XCTest
@testable import TivvelCore

// MARK: - helpers

final class Clock {
    var now = Date(timeIntervalSince1970: 1_800_000_000)
    func advance(_ s: TimeInterval) { now = now.addingTimeInterval(s) }
}

private func event(_ name: String, _ session: String = "s1", cwd: String? = "/Users/me/Dev/alpha",
                   tool: String? = nil, notificationType: String? = nil) -> HookEvent {
    HookEvent(hookEventName: name, sessionId: session, cwd: cwd, toolName: tool,
              notificationType: notificationType, message: nil)
}

private func tracker(_ clock: Clock) -> SessionTracker {
    SessionTracker(now: { clock.now }, workingToThinkingDelay: 1.5, staleAfter: 900)
}

// MARK: - HookEvent decoding

final class HookEventTests: XCTestCase {
    func testDecodesClaudeCodeHookJSON() throws {
        let json = """
        {"hook_event_name":"PreToolUse","session_id":"abc","cwd":"/Users/me/Dev/beta",
         "tool_name":"Bash","tool_input":{"command":"ls"},"transcript_path":"/x.jsonl"}
        """.data(using: .utf8)!
        let e = try JSONDecoder().decode(HookEvent.self, from: json)
        XCTAssertEqual(e.hookEventName, "PreToolUse")
        XCTAssertEqual(e.sessionId, "abc")
        XCTAssertEqual(e.cwd, "/Users/me/Dev/beta")
        XCTAssertEqual(e.toolName, "Bash")
        XCTAssertNil(e.notificationType)
    }

    func testDecodesNotification() throws {
        let json = #"{"hook_event_name":"Notification","session_id":"a","notification_type":"idle_prompt","message":"waiting"}"#
        let e = try JSONDecoder().decode(HookEvent.self, from: json.data(using: .utf8)!)
        XCTAssertEqual(e.notificationType, "idle_prompt")
        XCTAssertEqual(e.message, "waiting")
    }
}

// MARK: - SessionTracker

final class SessionTrackerTests: XCTestCase {
    func testStartsIdle() {
        let t = tracker(Clock())
        XCTAssertEqual(t.snapshot.state, .idle)
        XCTAssertNil(t.snapshot.project)
    }

    func testPromptThenToolThenStop() {
        let c = Clock(); let t = tracker(c)
        t.handle(event("SessionStart"))
        XCTAssertEqual(t.snapshot.state, .idle)
        t.handle(event("UserPromptSubmit"))
        XCTAssertEqual(t.snapshot.state, .thinking)
        XCTAssertEqual(t.snapshot.project, "alpha")          // last path component of cwd
        t.handle(event("PreToolUse", tool: "Edit"))
        XCTAssertEqual(t.snapshot.state, .working)
        t.handle(event("Stop"))
        XCTAssertEqual(t.snapshot.state, .done)
    }

    func testPostToolUseFallsBackToThinkingOnlyAfterDelay() {
        let c = Clock(); let t = tracker(c)
        t.handle(event("UserPromptSubmit"))
        t.handle(event("PreToolUse", tool: "Bash"))
        t.handle(event("PostToolUse", tool: "Bash"))
        t.tick()
        XCTAssertEqual(t.snapshot.state, .working, "no flicker between back-to-back tools")
        c.advance(1.0); t.tick()
        XCTAssertEqual(t.snapshot.state, .working)
        c.advance(0.6); t.tick()
        XCTAssertEqual(t.snapshot.state, .thinking)
    }

    func testNextToolCancelsPendingFallback() {
        let c = Clock(); let t = tracker(c)
        t.handle(event("PreToolUse", tool: "Read"))
        t.handle(event("PostToolUse", tool: "Read"))
        c.advance(1.0)
        t.handle(event("PreToolUse", tool: "Edit"))
        c.advance(1.0); t.tick()
        XCTAssertEqual(t.snapshot.state, .working)
    }

    func testQuestionToolsMeanInput() {
        let t = tracker(Clock())
        t.handle(event("PreToolUse", tool: "AskUserQuestion"))
        XCTAssertEqual(t.snapshot.state, .input)
        let t2 = tracker(Clock())
        t2.handle(event("PreToolUse", tool: "ExitPlanMode"))
        XCTAssertEqual(t2.snapshot.state, .input)
    }

    func testPermissionRequestMeansInputAndPostToolUseResumes() {
        let c = Clock(); let t = tracker(c)
        t.handle(event("PreToolUse", tool: "Bash"))
        t.handle(event("PermissionRequest", tool: "Bash"))
        XCTAssertEqual(t.snapshot.state, .input)
        t.handle(event("PostToolUse", tool: "Bash"))          // permission granted, tool ran
        XCTAssertEqual(t.snapshot.state, .thinking)
    }

    func testNotificationIsInputExceptIdlePrompt() {
        let t = tracker(Clock())
        t.handle(event("UserPromptSubmit"))
        t.handle(event("Notification", notificationType: "idle_prompt"))
        XCTAssertEqual(t.snapshot.state, .thinking, "idle_prompt is only a reminder, not a question")
        t.handle(event("Notification", notificationType: "permission_prompt"))
        XCTAssertEqual(t.snapshot.state, .input)
    }

    func testSessionEndRemovesSession() {
        let t = tracker(Clock())
        t.handle(event("UserPromptSubmit"))
        t.handle(event("SessionEnd"))
        XCTAssertEqual(t.snapshot.state, .idle)
        XCTAssertEqual(t.snapshot.counts.values.reduce(0, +), 0)
    }

    func testUnknownEventIsIgnored() {
        let t = tracker(Clock())
        t.handle(event("UserPromptSubmit"))
        t.handle(event("SomethingNew"))
        XCTAssertEqual(t.snapshot.state, .thinking)
    }

    func testPriorityAcrossSessions() {
        let t = tracker(Clock())
        t.handle(event("UserPromptSubmit", "a", cwd: "/p/a"))           // thinking
        t.handle(event("PreToolUse", "b", cwd: "/p/b", tool: "Edit"))  // working
        XCTAssertEqual(t.snapshot.state, .working)
        t.handle(event("Stop", "c", cwd: "/p/c"))                      // done
        XCTAssertEqual(t.snapshot.state, .done)
        t.handle(event("PermissionRequest", "d", cwd: "/p/d"))         // input wins over everything
        XCTAssertEqual(t.snapshot.state, .input)
        XCTAssertEqual(t.snapshot.project, "d")
        XCTAssertEqual(t.snapshot.counts[.thinking], 1)
        XCTAssertEqual(t.snapshot.counts[.working], 1)
        XCTAssertEqual(t.snapshot.counts[.done], 1)
        XCTAssertEqual(t.snapshot.counts[.input], 1)
    }

    func testStaleWorkingSessionGoesIdle() {
        let c = Clock(); let t = tracker(c)
        t.handle(event("PreToolUse", tool: "Bash"))
        c.advance(899); t.tick()
        XCTAssertEqual(t.snapshot.state, .working)
        c.advance(2); t.tick()
        XCTAssertEqual(t.snapshot.state, .idle, "Esc-interrupted sessions must not stay busy forever")
    }

    func testDoneAndInputAreNotStaled() {
        let c = Clock(); let t = tracker(c)
        t.handle(event("Stop"))
        c.advance(5000); t.tick()
        XCTAssertEqual(t.snapshot.state, .done)
    }

    func testIsBusyAndLastBusyAt() {
        let c = Clock(); let t = tracker(c)
        XCTAssertFalse(t.isBusy)
        XCTAssertNil(t.lastBusyAt)
        t.handle(event("UserPromptSubmit"))
        XCTAssertTrue(t.isBusy)                                  // thinking counts as busy
        c.advance(10)
        t.handle(event("PreToolUse", tool: "Edit"))
        XCTAssertTrue(t.isBusy)                                  // working counts as busy
        let busyTime = c.now
        c.advance(5)
        t.handle(event("Stop"))
        XCTAssertFalse(t.isBusy)                                 // done is not busy
        XCTAssertEqual(t.lastBusyAt, busyTime.addingTimeInterval(5), "time it stopped being busy")
        t.handle(event("PermissionRequest", "z"))
        XCTAssertFalse(t.isBusy)                                 // waiting for the user is not busy
    }

    func testHandleJSONData() throws {
        let t = tracker(Clock())
        try t.handle(json: #"{"hook_event_name":"UserPromptSubmit","session_id":"q","cwd":"/a/b/gamma"}"#.data(using: .utf8)!)
        XCTAssertEqual(t.snapshot.state, .thinking)
        XCTAssertEqual(t.snapshot.project, "gamma")
        XCTAssertThrowsError(try t.handle(json: Data("not json".utf8)))
    }
}

// MARK: - HooksInstaller

final class HooksInstallerTests: XCTestCase {
    var dir: URL!
    var settings: URL { dir.appendingPathComponent("settings.json") }

    override func setUpWithError() throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("tivvel-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }
    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: dir) }

    private func load() throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: Data(contentsOf: settings)) as! [String: Any]
    }
    private func ourCommands(_ s: [String: Any]) -> [String: Int] {
        var out: [String: Int] = [:]
        for (ev, groups) in (s["hooks"] as? [String: Any]) ?? [:] {
            for g in groups as! [[String: Any]] {
                for h in g["hooks"] as! [[String: Any]] where (h["command"] as? String)?.contains(HooksInstaller.marker) == true {
                    out[ev, default: 0] += 1
                }
            }
        }
        return out
    }

    private let existing = """
    {
      "model": "opus",
      "permissions": {"allow": ["Bash(ls:*)"]},
      "hooks": {
        "PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "python3 ~/guard.py"}]}],
        "Stop": [{"matcher": "", "hooks": [{"type": "command", "command": "say done"}]}]
      }
    }
    """

    func testInstallIntoMissingFileCreatesIt() throws {
        let backup = try HooksInstaller.install(settingsURL: settings, port: 47900)
        XCTAssertNil(backup, "nothing to back up")
        let s = try load()
        XCTAssertEqual(Set(ourCommands(s).keys), Set(HooksInstaller.events))
        XCTAssertTrue(HooksInstaller.isInstalled(settingsURL: settings))
    }

    func testInstallKeepsEverythingElseAndBacksUp() throws {
        try existing.write(to: settings, atomically: false, encoding: .utf8)
        let backup = try HooksInstaller.install(settingsURL: settings, port: 47900)
        let b = try XCTUnwrap(backup)
        XCTAssertTrue(b.lastPathComponent.hasPrefix("settings.json.bak-tivvel-"))
        XCTAssertEqual(try String(contentsOf: b, encoding: .utf8), existing, "backup is the untouched original")
        let s = try load()
        XCTAssertEqual(s["model"] as? String, "opus")
        XCTAssertNotNil(s["permissions"])
        let pre = (s["hooks"] as! [String: Any])["PreToolUse"] as! [[String: Any]]
        let allCommands = pre.flatMap { ($0["hooks"] as! [[String: Any]]).compactMap { $0["command"] as? String } }
        XCTAssertTrue(allCommands.contains("python3 ~/guard.py"), "the owner's own hooks stay")
        let stop = (s["hooks"] as! [String: Any])["Stop"] as! [[String: Any]]
        XCTAssertTrue(stop.flatMap { ($0["hooks"] as! [[String: Any]]).compactMap { $0["command"] as? String } }.contains("say done"))
    }

    func testInstallIsIdempotent() throws {
        try existing.write(to: settings, atomically: false, encoding: .utf8)
        _ = try HooksInstaller.install(settingsURL: settings, port: 47900)
        _ = try HooksInstaller.install(settingsURL: settings, port: 47900)
        let counts = ourCommands(try load())
        for ev in HooksInstaller.events { XCTAssertEqual(counts[ev], 1, "exactly one Tivvel hook for \(ev)") }
    }

    func testCommandPostsToLocalhostAndNeverFails() {
        let c = HooksInstaller.command(port: 47900)
        XCTAssertTrue(c.contains("http://127.0.0.1:47900/hook"))
        XCTAssertTrue(c.hasPrefix("curl -q --noproxy 127.0.0.1 "), "local hook payloads bypass curl configuration and proxies")
        XCTAssertTrue(c.contains("--data-binary @-"), "hook JSON arrives on stdin")
        XCTAssertTrue(c.hasSuffix("|| true"), "a stopped pet must never break Claude Code")
        for field in ["PID", "Bundle", "Term", "TTY", "ITerm"] {
            XCTAssertTrue(c.contains("X-Tivvel-\(field):"))
        }
        XCTAssertFalse(c.contains("DeskPet"))
    }

    private let earlyCommand = "curl -s -m 1 --connect-timeout 0.5 -X POST -H 'Content-Type: application/json' --data-binary @- http://127.0.0.1:47900/hook >/dev/null 2>&1 || true"
    private let ownerCommand = "curl -I http://127.0.0.1:47900/hook"

    private func writeMixedHooks(includeCurrent: Bool) throws {
        let current = HooksInstaller.command(port: 47900)
        let legacy = #"curl -s -m 1 --connect-timeout 0.5 -X POST -H 'Content-Type: application/json' -H 'Expect:' -H "X-DeskPet-PID: $PPID" -H "X-DeskPet-Bundle: ${__CFBundleIdentifier:-}" -H "X-DeskPet-Term: ${TERM_PROGRAM:-}" -H "X-DeskPet-TTY: $(ps -o tty= -p $PPID 2>/dev/null)" -H "X-DeskPet-ITerm: ${ITERM_SESSION_ID:-}" --data-binary @- http://127.0.0.1:47900/hook >/dev/null 2>&1 || true"#
        var commands = [ownerCommand, earlyCommand, legacy]
        if includeCurrent { commands.append(current) }
        let group: [String: Any] = ["matcher": "Bash", "hooks": commands.map { ["type": "command", "command": $0] }]
        let hooks = Dictionary(uniqueKeysWithValues: HooksInstaller.events.map { ($0, [group]) })
        try JSONSerialization.data(withJSONObject: ["hooks": hooks]).write(to: settings)
    }

    func testConnectMigratesLegacyHooksAndDeduplicatesMixedInstalls() throws {
        for includeCurrent in [false, true] {
            try writeMixedHooks(includeCurrent: includeCurrent)
            XCTAssertTrue(HooksInstaller.isInstalled(settingsURL: settings))
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: settings.path)
            let before = try Data(contentsOf: settings)
            let backup = try XCTUnwrap(HooksInstaller.install(settingsURL: settings, port: 47900))
            XCTAssertEqual(try Data(contentsOf: backup), before)
            let attributes = try FileManager.default.attributesOfItem(atPath: settings.path)
            XCTAssertEqual(attributes[.posixPermissions] as? Int, 0o600)
            let hooks = try XCTUnwrap(try load()["hooks"] as? [String: [[String: Any]]])
            for event in HooksInstaller.events {
                let groups = try XCTUnwrap(hooks[event])
                XCTAssertEqual(groups.compactMap { $0["matcher"] as? String }, ["Bash", ""])
                let commands = groups.flatMap { ($0["hooks"] as? [[String: Any]]) ?? [] }
                XCTAssertEqual(commands.compactMap { $0["command"] as? String }, [ownerCommand, HooksInstaller.command(port: 47900)])
            }
        }
    }

    func testDisconnectRemovesBothGenerationsFromMixedGroups() throws {
        try writeMixedHooks(includeCurrent: true)
        let result = try HooksInstaller.uninstall(settingsURL: settings)
        XCTAssertEqual(result.removed, 3 * HooksInstaller.events.count)
        XCTAssertFalse(HooksInstaller.isInstalled(settingsURL: settings))
        let hooks = try XCTUnwrap(try load()["hooks"] as? [String: [[String: Any]]])
        for event in HooksInstaller.events {
            let groups = try XCTUnwrap(hooks[event])
            XCTAssertEqual(groups.count, 1)
            XCTAssertEqual(groups.first?["matcher"] as? String, "Bash")
            XCTAssertEqual(groups.first?["hooks"] as? [[String: String]], [["type": "command", "command": ownerCommand]])
        }
    }

    func testUninstallRemovesOnlyOurs() throws {
        try existing.write(to: settings, atomically: false, encoding: .utf8)
        _ = try HooksInstaller.install(settingsURL: settings, port: 47900)
        let result = try HooksInstaller.uninstall(settingsURL: settings)
        XCTAssertEqual(result.removed, HooksInstaller.events.count)
        XCTAssertNotNil(result.backup)
        let s = try load()
        XCTAssertTrue(ourCommands(s).isEmpty)
        let hooks = s["hooks"] as! [String: Any]
        XCTAssertNotNil(hooks["PreToolUse"]); XCTAssertNotNil(hooks["Stop"])
        XCTAssertNil(hooks["SessionStart"], "event arrays left empty by uninstall are removed")
        XCTAssertFalse(HooksInstaller.isInstalled(settingsURL: settings))
    }

    func testUninstallOnFileWithOnlyOurHooksDropsHooksKey() throws {
        _ = try HooksInstaller.install(settingsURL: settings, port: 47900)
        _ = try HooksInstaller.uninstall(settingsURL: settings)
        XCTAssertNil(try load()["hooks"])
    }

    func testDoesNotEscapeSlashesInTheOwnersFile() throws {
        try existing.write(to: settings, atomically: false, encoding: .utf8)
        _ = try HooksInstaller.install(settingsURL: settings, port: 47900)
        let text = try String(contentsOf: settings, encoding: .utf8)
        XCTAssertTrue(text.contains("http://127.0.0.1:47900/hook"))
        XCTAssertTrue(text.contains("~/guard.py"), "paths in the owner's hooks stay readable")
        XCTAssertFalse(text.contains("\\/"))
    }

    func testRefusesToOverwriteBrokenJSON() throws {
        try "{ this is not json".write(to: settings, atomically: false, encoding: .utf8)
        XCTAssertThrowsError(try HooksInstaller.install(settingsURL: settings, port: 47900))
        XCTAssertEqual(try String(contentsOf: settings, encoding: .utf8), "{ this is not json", "never clobber a file we cannot parse")
    }
}

// MARK: - SleepPolicy

final class SleepPolicyTests: XCTestCase {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let ac = PowerReading(onBattery: false, batteryPercent: 90, thermal: .nominal)

    private func decide(enabled: Bool = true, busy: Bool, lastBusy: TimeInterval? = nil, power: PowerReading? = nil) -> Bool {
        SleepPolicy.shouldPreventSleep(enabled: enabled, isBusy: busy,
                                       lastBusyAt: lastBusy.map { now.addingTimeInterval(-$0) },
                                       now: now, grace: 60, power: power ?? ac)
    }

    func testPreventsWhileBusy() { XCTAssertTrue(decide(busy: true)) }
    func testDisabledNeverPrevents() { XCTAssertFalse(decide(enabled: false, busy: true)) }
    func testGraceAfterBusy() {
        XCTAssertTrue(decide(busy: false, lastBusy: 30))
        XCTAssertFalse(decide(busy: false, lastBusy: 61))
        XCTAssertFalse(decide(busy: false, lastBusy: nil))
    }
    func testHotMachineAlwaysAllowsSleep() {
        XCTAssertTrue(decide(busy: true, power: PowerReading(onBattery: false, batteryPercent: 90, thermal: .fair)))
        XCTAssertFalse(decide(busy: true, power: PowerReading(onBattery: false, batteryPercent: 90, thermal: .serious)))
        XCTAssertFalse(decide(busy: true, power: PowerReading(onBattery: true, batteryPercent: 90, thermal: .critical)))
    }
    func testLowBatteryOnlyMattersOnBattery() {
        XCTAssertTrue(decide(busy: true, power: PowerReading(onBattery: true, batteryPercent: 20, thermal: .nominal)))
        XCTAssertFalse(decide(busy: true, power: PowerReading(onBattery: true, batteryPercent: 19, thermal: .nominal)))
        XCTAssertTrue(decide(busy: true, power: PowerReading(onBattery: false, batteryPercent: 5, thermal: .nominal)),
                      "charging: low battery does not matter")
        XCTAssertTrue(decide(busy: true, power: PowerReading(onBattery: true, batteryPercent: nil, thermal: .nominal)),
                      "unknown level: do not block on a guess")
    }
}

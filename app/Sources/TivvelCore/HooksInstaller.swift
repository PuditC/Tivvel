import Foundation

public enum HooksInstaller {
    public static let marker = "127.0.0.1:47900/hook"
    public static let events = ["SessionStart", "SessionEnd", "UserPromptSubmit", "PreToolUse", "PostToolUse", "Notification", "PermissionRequest", "Stop"]

    public static func command(port: Int) -> String {
        "curl -q --noproxy 127.0.0.1 -s -m 1 --connect-timeout 0.5 -X POST -H 'Content-Type: application/json' -H 'Expect:' -H \"X-Tivvel-PID: $PPID\" -H \"X-Tivvel-Bundle: ${__CFBundleIdentifier:-}\" -H \"X-Tivvel-Term: ${TERM_PROGRAM:-}\" -H \"X-Tivvel-TTY: $(ps -o tty= -p $PPID 2>/dev/null)\" -H \"X-Tivvel-ITerm: ${ITERM_SESSION_ID:-}\" --data-binary @- http://127.0.0.1:\(port)/hook >/dev/null 2>&1 || true"
    }

    @discardableResult
    public static func install(settingsURL: URL, port: Int) throws -> URL? {
        let exists = FileManager.default.fileExists(atPath: settingsURL.path)
        var settings = try readSettings(settingsURL, exists: exists)
        guard var hooks = (settings["hooks"] ?? [:]) as? [String: Any] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        removeManagedHooks(from: &hooks, port: port)

        for event in events {
            guard var groups = (hooks[event] ?? []) as? [[String: Any]] else {
                throw CocoaError(.fileReadCorruptFile)
            }
            groups.append(["matcher": "", "hooks": [["type": "command", "command": command(port: port), "timeout": 2]]])
            hooks[event] = groups
        }
        settings["hooks"] = hooks

        let backup = try backupIfNeeded(settingsURL, exists: exists)
        try write(settings, to: settingsURL)
        return backup
    }

    @discardableResult
    public static func uninstall(settingsURL: URL, port: Int = 47900) throws -> (removed: Int, backup: URL?) {
        guard FileManager.default.fileExists(atPath: settingsURL.path) else { return (0, nil) }
        var settings = try readSettings(settingsURL, exists: true)
        guard var hooks = settings["hooks"] as? [String: Any] else { return (0, nil) }
        let removed = removeManagedHooks(from: &hooks, port: port)
        guard removed > 0 else { return (0, nil) }
        if hooks.isEmpty { settings.removeValue(forKey: "hooks") } else { settings["hooks"] = hooks }
        let backup = try backupIfNeeded(settingsURL, exists: true)
        try write(settings, to: settingsURL)
        return (removed, backup)
    }

    public static func isInstalled(settingsURL: URL, port: Int = 47900) -> Bool {
        guard let data = try? Data(contentsOf: settingsURL),
              let settings = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let hooks = settings["hooks"] as? [String: Any] else { return false }
        return events.allSatisfy { event in
            guard let groups = hooks[event] as? [[String: Any]] else { return false }
            return groups.contains { group in
                (group["hooks"] as? [[String: Any]])?.contains { isManaged($0, port: port) } == true
            }
        }
    }

    private static func readSettings(_ url: URL, exists: Bool) throws -> [String: Any] {
        guard exists else { return [:] }
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        guard let settings = object as? [String: Any] else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return settings
    }

    private static func write(_ settings: [String: Any], to url: URL) throws {
        let data = try JSONSerialization.data(withJSONObject: settings, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        let files = FileManager.default
        let directory = url.deletingLastPathComponent()
        try files.createDirectory(at: directory, withIntermediateDirectories: true)
        // Stage beside the settings file so atomic replacement also works on external volumes.
        let staging = directory.appendingPathComponent(".tivvel-\(UUID().uuidString)")
        try files.createDirectory(at: staging, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        defer { try? files.removeItem(at: staging) }
        let staged = staging.appendingPathComponent(url.lastPathComponent)
        try data.write(to: staged)
        if files.fileExists(atPath: url.path) {
            _ = try files.replaceItemAt(url, withItemAt: staged)
        } else {
            try files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: staged.path)
            try files.moveItem(at: staged, to: url)
        }
    }

    private static func backupIfNeeded(_ url: URL, exists: Bool) throws -> URL? {
        guard exists else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let stem = url.lastPathComponent + ".bak-tivvel-" + formatter.string(from: Date())
        let directory = url.deletingLastPathComponent()
        var candidate = directory.appendingPathComponent(stem)
        var counter = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = directory.appendingPathComponent("\(stem)-\(counter)")
            counter += 1
        }
        try FileManager.default.copyItem(at: url, to: candidate)
        return candidate
    }

    @discardableResult
    private static func removeManagedHooks(from hooks: inout [String: Any], port: Int) -> Int {
        var removed = 0
        for (event, value) in hooks {
            guard let groups = value as? [[String: Any]] else { continue }
            let kept = groups.compactMap { group -> [String: Any]? in
                guard let commands = group["hooks"] as? [[String: Any]] else { return group }
                let remaining = commands.filter { !isManaged($0, port: port) }
                guard remaining.count != commands.count else { return group }
                removed += commands.count - remaining.count
                guard !remaining.isEmpty else { return nil }
                var updated = group
                updated["hooks"] = remaining
                return updated
            }
            if !groups.isEmpty { hooks[event] = kept.isEmpty ? nil : kept }
        }
        return removed
    }

    private static func isManaged(_ hook: [String: Any], port: Int) -> Bool {
        guard hook["type"] as? String == "command", let command = hook["command"] as? String else { return false }
        let destination = "http://127.0.0.1:\(port)/hook"
        guard command.hasPrefix("curl "), command.contains(destination + " ") || command.hasSuffix(destination) else { return false }
        if command.contains("X-Tivvel-") || command.contains("X-DeskPet-") { return true }

        // The first installers sent the JSON without terminal headers.
        let prefix = "curl -s -m 1 --connect-timeout 0.5 -X POST -H 'Content-Type: application/json' "
        let suffix = "--data-binary @- " + destination + " >/dev/null 2>&1 || true"
        return command == prefix + suffix || command == prefix + "-H 'Expect:' " + suffix
    }
}

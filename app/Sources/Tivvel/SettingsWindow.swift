import AppKit
import SwiftUI
import ServiceManagement
import UserNotifications
import TivvelCore

final class SettingsController: NSObject {
    private var window: NSWindow?
    let tracker: SessionTracker; let pet: PetWindow; let sleep: SleepGuard; var changed: (() -> Void)?
    init(tracker: SessionTracker, pet: PetWindow, sleep: SleepGuard) { self.tracker = tracker; self.pet = pet; self.sleep = sleep }
    func show() { NSApp.activate(ignoringOtherApps: true); if window == nil { let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 510, height: 510), styleMask: [.titled, .closable], backing: .buffered, defer: false); w.title = "Tivvel"; w.isReleasedWhenClosed = false; w.contentView = NSHostingView(rootView: SettingsView(controller: self)); window = w }; window?.center(); window?.makeKeyAndOrderFront(nil) }
    func connect() { let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/settings.json"); try? HooksInstaller.install(settingsURL: url, port: 47900); changed?() }
    func requestNotifications() { UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in DispatchQueue.main.async { self.changed?() } } }
    func installHelper() { guard let script = Bundle.main.url(forResource: "sleep-helper-install", withExtension: "sh", subdirectory: "scripts") else { return }; var error: NSDictionary?; NSAppleScript(source: "do shell script \"'\(script.path)' '\(NSUserName())'\" with administrator privileges")?.executeAndReturnError(&error); sleep.update(tracker: tracker); changed?() }
    func close() { window?.orderOut(nil) }
}

private struct SettingsView: View {
    let controller: SettingsController
    @State private var size = UserDefaults.standard.object(forKey: "petSize") as? Double ?? 200
    @State private var sleep = UserDefaults.standard.object(forKey: "sleepEnabled") as? Bool ?? true
    @State private var sound = UserDefaults.standard.object(forKey: "soundEnabled") as? Bool ?? true
    @State private var outfit = UserDefaults.standard.string(forKey: "outfit") ?? "auto"
    @State private var language = UserDefaults.standard.string(forKey: "language") ?? "system"
    var body: some View { VStack(alignment: .leading, spacing: 11) {
        row(L("connect"), ok: HooksInstaller.isInstalled(settingsURL: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/settings.json"))) { Button(L("connect")) { controller.connect() } }; Text(L("backup")).font(.caption).foregroundStyle(.secondary)
        Toggle(L("awake"), isOn: $sleep).onChange(of: sleep) { UserDefaults.standard.set($0, forKey: "sleepEnabled"); controller.changed?() }; HStack { Text(L("pmset")).font(.caption).foregroundStyle(.secondary); Spacer(); Button(L("permissions")) { controller.installHelper() } }
        row(L("notifications"), ok: false) { Button(L("notifications")) { controller.requestNotifications() } }
        HStack { Text(L("petSize")); Slider(value: $size, in: 120...400, step: 1).onChange(of: size) { controller.pet.setSize($0) }; Text("\(Int(size)) px").frame(width: 52) }
        Toggle(L("sound"), isOn: $sound).onChange(of: sound) { UserDefaults.standard.set($0, forKey: "soundEnabled") }
        Picker(L("outfit"), selection: $outfit) { ForEach(["auto", "none", "christmas", "newyear", "chinesenewyear", "valentine", "songkran", "loykrathong", "halloween", "morning", "night"], id: \.self) { Text($0).tag($0) } }.onChange(of: outfit) { UserDefaults.standard.set($0, forKey: "outfit"); controller.pet.setOutfit($0) }
        Toggle(L("launchLogin"), isOn: Binding(get: { SMAppService.mainApp.status == .enabled }, set: { enabled in try? (enabled ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()) }))
        Picker(L("language"), selection: $language) { Text(L("system")).tag("system"); Text(L("english")).tag("en"); Text(L("thai")).tag("th") }.onChange(of: language) { UserDefaults.standard.set($0, forKey: "language"); controller.changed?() }
        HStack { Spacer(); Button(L("done")) { controller.close() }.keyboardShortcut(.defaultAction) }
    }.padding(18).frame(width: 510) }
    @ViewBuilder func row(_ text: String, ok: Bool, @ViewBuilder action: () -> some View) -> some View { HStack { Text(ok ? "✓" : "○").foregroundStyle(ok ? .green : .secondary); Text(text); Spacer(); action() } }
}

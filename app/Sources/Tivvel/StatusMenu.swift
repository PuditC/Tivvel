import AppKit
import ServiceManagement
import TivvelCore

final class StatusMenu: NSObject {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength); private let tracker: SessionTracker; private let pet: PetWindow; private let sleep: SleepGuard; var showSettings: (() -> Void)?
    init(tracker: SessionTracker, pet: PetWindow, sleep: SleepGuard) { self.tracker = tracker; self.pet = pet; self.sleep = sleep; super.init(); rebuild() }
    func rebuild() {
        item.button?.image = NSImage(systemSymbolName: tracker.snapshot.state == .input ? "questionmark.bubble.fill" : "pawprint.fill", accessibilityDescription: "Tivvel")
        let menu = NSMenu(); let snap = tracker.snapshot; let words: [PetState: String] = [.idle:L("idle"), .thinking:L("thinking"), .working:L("working"), .input:L("input"), .done:L("done")]
        let line = NSMenuItem(title: "\(words[snap.state]!)\(snap.project.map { " · \($0)" } ?? "")\(sleep.preventing ? " · กันหลับ" : sleep.stoppedReason.map { " · \($0)" } ?? "")", action: nil, keyEquivalent: ""); line.isEnabled = false; menu.addItem(line); menu.addItem(.separator())
        menu.addItem(withTitle: pet.panel.isVisible ? L("hide") : L("show"), action: #selector(togglePet), keyEquivalent: "") .target = self
        let preferences = menu.addItem(withTitle: L("settings"), action: #selector(settings), keyEquivalent: ","); preferences.target = self
        let settings = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/settings.json")
        let hook = menu.addItem(withTitle: HooksInstaller.isInstalled(settingsURL: settings) ? L("disconnect") : L("connect"), action: #selector(toggleHooks), keyEquivalent: ""); hook.target = self
        let outfits = NSMenu(); for (title, value) in [(L("outfitAuto"), "auto"), (L("outfitNone"), "none"), ("christmas", "christmas"), ("newyear", "newyear"), ("chinesenewyear", "chinesenewyear"), ("valentine", "valentine"), ("songkran", "songkran"), ("loykrathong", "loykrathong"), ("halloween", "halloween"), ("morning", "morning"), ("night", "night")] { let m = outfits.addItem(withTitle: title, action: #selector(setOutfit(_:)), keyEquivalent: ""); m.target = self; m.representedObject = value; m.state = (UserDefaults.standard.string(forKey: "outfit") ?? "auto") == value ? .on : .off }; let outfit = menu.addItem(withTitle: L("outfit"), action: nil, keyEquivalent: ""); outfit.submenu = outfits
        let sleepItem = menu.addItem(withTitle: L("awake"), action: #selector(toggleSleep), keyEquivalent: ""); sleepItem.target = self; sleepItem.state = (UserDefaults.standard.object(forKey: "sleepEnabled") as? Bool ?? true) ? .on : .off
        if sleep.helperMissing { let setup = menu.addItem(withTitle: L("sleepSetup"), action: #selector(installHelper), keyEquivalent: ""); setup.target = self }
        let login = menu.addItem(withTitle: L("launchLogin"), action: #selector(toggleLogin), keyEquivalent: ""); login.target = self; login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(.separator()); let quit = menu.addItem(withTitle: L("quit"), action: #selector(quit), keyEquivalent: "q"); quit.target = self; item.menu = menu
    }
    func contextMenu() -> NSMenu { rebuild(); return item.menu ?? NSMenu() }
    @objc private func togglePet() { pet.toggle(); rebuild() }
    @objc private func settings() { showSettings?() }
    @objc private func setOutfit(_ sender: NSMenuItem) { let value = sender.representedObject as! String; UserDefaults.standard.set(value, forKey: "outfit"); pet.setOutfit(value); rebuild() }
    @objc private func toggleSleep() { UserDefaults.standard.set(!(UserDefaults.standard.object(forKey: "sleepEnabled") as? Bool ?? true), forKey: "sleepEnabled"); rebuild() }
    @objc private func toggleHooks() { let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/settings.json"); let alert = NSAlert(); alert.messageText = L("connect"); alert.informativeText = L("backup"); alert.addButton(withTitle: L("confirm")); alert.addButton(withTitle: L("cancel")); guard alert.runModal() == .alertFirstButtonReturn else { return }; do { if HooksInstaller.isInstalled(settingsURL: url) { _ = try HooksInstaller.uninstall(settingsURL: url) } else { _ = try HooksInstaller.install(settingsURL: url, port: 47900) } } catch { NSAlert(error: error).runModal() }; rebuild() }
    @objc private func installHelper() { guard let script = Bundle.main.url(forResource: "sleep-helper-install", withExtension: "sh", subdirectory: "scripts") else { return }; let command = "\(script.path.replacingOccurrences(of: "'", with: "'\\''")) '\(NSUserName().replacingOccurrences(of: "'", with: "'\\''"))'"; var error: NSDictionary?; NSAppleScript(source: "do shell script \"\(command.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\""))\" with administrator privileges")?.executeAndReturnError(&error); sleep.update(tracker: tracker); rebuild() }
    @objc private func toggleLogin() { do { if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() } } catch { NSAlert(error: error).runModal() }; rebuild() }
    @objc private func quit() { NSApp.terminate(nil) }
}

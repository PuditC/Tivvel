import AppKit
import WebKit
import TivvelCore

final class PetSchemeHandler: NSObject, WKURLSchemeHandler {
    private let root: URL
    init(root: URL = PetSchemeHandler.findRoot()) { self.root = root.standardizedFileURL }
    static func findRoot() -> URL {
        if let bundled = Bundle.main.resourceURL?.appendingPathComponent("pet"), FileManager.default.fileExists(atPath: bundled.path) { return bundled }
        if let env = ProcessInfo.processInfo.environment["TIVVEL_WEB_ROOT"] { return URL(fileURLWithPath: env) }
        return URL(fileURLWithPath: FileManager.default.currentDirectoryPath).deletingLastPathComponent().appendingPathComponent("pet")
    }
    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        let path = task.request.url?.path.removingPercentEncoding ?? ""
        guard !path.contains("..") else { task.didFailWithError(URLError(.noPermissionsToReadFile)); return }
        let file = root.appendingPathComponent(path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))).standardizedFileURL
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file) else { task.didFailWithError(URLError(.fileDoesNotExist)); return }
        let mime = ["html":"text/html", "js":"text/javascript", "mjs":"text/javascript", "json":"application/json", "png":"image/png", "jpg":"image/jpeg", "jpeg":"image/jpeg", "webp":"image/webp", "css":"text/css"][file.pathExtension.lowercased()] ?? "application/octet-stream"
        task.didReceive(URLResponse(url: task.request.url!, mimeType: mime, expectedContentLength: data.count, textEncodingName: "utf-8")); task.didReceive(data); task.didFinish()
    }
    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}

private final class DragOverlay: NSView {
    var menuProvider: (() -> NSMenu)?; var clickHandler: (() -> Void)?; private var initial: NSPoint?; private var dragged = false
    override func mouseDown(with event: NSEvent) { initial = event.locationInWindow; dragged = false }
    override func mouseDragged(with event: NSEvent) { guard let window, let initial else { return }; let p = NSEvent.mouseLocation; dragged = dragged || hypot(p.x - window.frame.origin.x - initial.x, p.y - window.frame.origin.y - initial.y) > 3; window.setFrameOrigin(NSPoint(x: p.x - initial.x, y: p.y - initial.y)); UserDefaults.standard.set(NSStringFromPoint(window.frame.origin), forKey: "petOrigin") }
    override func mouseUp(with event: NSEvent) { if !dragged { clickHandler?() }; initial = nil }
    override func rightMouseDown(with event: NSEvent) { if let menu = menuProvider?() { NSMenu.popUpContextMenu(menu, with: event, for: self) } }
}

final class PetWindow: NSObject, NSWindowDelegate, WKNavigationDelegate {
    let panel: NSPanel; let webView: WKWebView; private let overlay = DragOverlay()
    var menuProvider: (() -> NSMenu)? { didSet { overlay.menuProvider = menuProvider } }
    var clickHandler: (() -> Void)? { didSet { overlay.clickHandler = clickHandler } }
    init(show: Bool = true) {
        let side = CGFloat(UserDefaults.standard.object(forKey: "petSize") as? Double ?? 200); let size = NSSize(width: side, height: side); let origin: NSPoint
        if let value = UserDefaults.standard.string(forKey: "petOrigin") { origin = NSPointFromString(value) } else { let f = NSScreen.main?.visibleFrame ?? .zero; origin = NSPoint(x: f.maxX - 218, y: f.minY + 18) }
        panel = NSPanel(contentRect: NSRect(origin: origin, size: size), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false; panel.level = .floating; panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let config = WKWebViewConfiguration(); config.setURLSchemeHandler(PetSchemeHandler(), forURLScheme: "tivvel")
        webView = WKWebView(frame: NSRect(origin: .zero, size: size), configuration: config); webView.setValue(false, forKey: "drawsBackground"); panel.contentView = webView
        super.init()
        panel.delegate = self; webView.navigationDelegate = self
        overlay.frame = webView.bounds; overlay.autoresizingMask = [.width, .height]; webView.addSubview(overlay)
        let outfit = UserDefaults.standard.string(forKey: "outfit") ?? "auto"; webView.load(URLRequest(url: URL(string: "tivvel://app/pet.html?size=\(Int(side))&outfit=\(outfit)")!)); if show { panel.orderFrontRegardless() }
        if show { hitTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 20, repeats: true) { [weak self] _ in self?.updateClickThrough() } }
    }
    deinit { hitTimer?.invalidate() }

    private var onScreen: Bool { panel.isVisible && panel.occlusionState.contains(.visible) }
    func windowDidChangeOcclusionState(_ notification: Notification) { updateVisibility() }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Visibility and state can both arrive before the page installs window.pet.
        updateVisibility()
        sendState()
    }
    private func updateVisibility() {
        evaluate("window.pet && window.pet.setPaused(\(!onScreen))")
        updateClickThrough()
    }

    // Clicks on transparent parts of the square window fall through to the apps behind it:
    // the window only takes the mouse while the pointer is over something the page actually draws.
    private var hitTimer: Timer?; private var hitPending = false
    private func updateClickThrough() {
        // Outside the frame the check is a cheap point test; the page is only asked while hovering.
        guard panel.isVisible, NSEvent.pressedMouseButtons == 0 else { return }   // never switch mid-click or mid-drag
        let p = NSEvent.mouseLocation, f = panel.frame
        guard f.contains(p) else { panel.ignoresMouseEvents = true; return }
        guard !hitPending else { return }; hitPending = true
        let script = "(window.pet && typeof window.pet.hitTest === 'function') ? window.pet.hitTest(\(p.x - f.minX), \(f.maxY - p.y)) : true"
        webView.evaluateJavaScript(script) { [weak self] value, _ in guard let self else { return }; self.hitPending = false; self.panel.ignoresMouseEvents = !((value as? Bool) ?? true) }
    }
    private var latestState: String?
    func set(snapshot: Snapshot) {
        // Resent every tick on purpose: the page ignores repeats, and this heals a page that missed one.
        latestState = snapshot.state.rawValue
        sendState()
    }
    private func sendState() {
        if let latestState { evaluate("window.pet && window.pet.setState('\(latestState)')") }
    }
    func setOutfit(_ outfit: String) { evaluate("window.pet && window.pet.setOutfit('\(outfit)')") }
    func setSize(_ value: Double) { let old = panel.frame; let size = CGFloat(value); panel.setFrame(NSRect(x: old.maxX - size, y: old.maxY - size, width: size, height: size), display: true); UserDefaults.standard.set(value, forKey: "petSize") }
    private func evaluate(_ script: String) { webView.evaluateJavaScript(script) { _, _ in } }
    func toggle() { panel.isVisible ? panel.orderOut(nil) : panel.orderFrontRegardless() }
}

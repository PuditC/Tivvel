import AppKit

let app = NSApplication.shared
let delegate = AppDelegate(selfTest: CommandLine.arguments.contains("--selftest"))
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()

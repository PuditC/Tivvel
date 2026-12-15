// swift-tools-version:5.10
import PackageDescription

let package = Package(
    name: "Tivvel",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Tivvel", targets: ["Tivvel"])],
    targets: [
        // Pure logic, no AppKit: hook events -> pet state, settings.json hook installer, sleep policy.
        .target(name: "TivvelCore"),
        // The app: floating pet window (WKWebView), menu bar, hook server, sleep guard.
        .executableTarget(name: "Tivvel", dependencies: ["TivvelCore"]),
        .testTarget(name: "TivvelCoreTests", dependencies: ["TivvelCore"]),
    ]
)

// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Lyrify",
    platforms: [.macOS(.v26)],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "3.1.0"),
    ],
    targets: [
        // Rules and data logic with no SwiftUI, so tests run without the app.
        .target(name: "LyrifyKit"),
        .executableTarget(
            name: "Lyrify",
            dependencies: ["LyrifyKit", "KeyboardShortcuts"],
            // App code runs on the main thread unless you say otherwise.
            swiftSettings: [.defaultIsolation(MainActor.self)]
        ),
        .testTarget(name: "LyrifyKitTests", dependencies: ["LyrifyKit"]),
    ]
)

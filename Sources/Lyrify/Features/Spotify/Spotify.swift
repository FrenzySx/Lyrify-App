import AppKit
import LyrifyKit

nonisolated enum Spotify {
    static let bundleID = "com.spotify.client"

    static var isRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
    }

    static func openAutomationSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!)
    }

    private static let queue = DispatchQueue(label: "Lyrify.spotify", qos: .userInitiated)

    // A read takes about 120 ms, so it runs on one serial queue and never on the main thread.
    nonisolated(unsafe) private static var script: NSAppleScript?

    static func read() async -> SpotifyReading {
        await withCheckedContinuation { continuation in
            queue.async { continuation.resume(returning: readNow()) }
        }
    }

    static func seek(to seconds: Double) async {
        await withCheckedContinuation { continuation in
            queue.async {
                seekNow(seconds)
                continuation.resume()
            }
        }
    }

    /// Never launches Spotify. Call only from `queue`.
    private static func seekNow(_ seconds: Double) {
        guard isRunning else { return }
        var error: NSDictionary?
        let source = "tell application id \"\(bundleID)\" to set player position to \(String(format: "%.3f", seconds))"
        _ = NSAppleScript(source: source)?.executeAndReturnError(&error)

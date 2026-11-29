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
    }

    /// Never launches Spotify. Call only from `queue`.
    private static func readNow() -> SpotifyReading {
        guard isRunning else { return .notRunning }
        if script == nil {
            script = NSAppleScript(source: """
            tell application id "\(bundleID)"
                if player state is stopped then return {}
                set art to ""
                try
                    set art to artwork url of current track
                end try
                return {name of current track, artist of current track, album of current track, duration of current track, (player position * 1000) as integer, player state is playing, id of current track, art}
            end tell
            """)
        }
        var error: NSDictionary?
        guard let result = script?.executeAndReturnError(&error) else {
            return (error?["NSAppleScriptErrorNumber"] as? Int) == -1743 ? .noPermission : .notRunning
        }
        if result.numberOfItems == 0 { return .stopped }
        guard result.numberOfItems == 8,
              let title = result.atIndex(1)?.stringValue,
              let artist = result.atIndex(2)?.stringValue,
              let album = result.atIndex(3)?.stringValue,
              let duration = result.atIndex(4)?.int32Value,
              let position = result.atIndex(5)?.int32Value,
              let playing = result.atIndex(6)?.booleanValue,
              let id = result.atIndex(7)?.stringValue
        else { return .notRunning }
        let track = Track(title: title, artist: artist, album: album, duration: Double(duration) / 1000, id: id, artworkURL: result.atIndex(8)?.stringValue ?? "")
        return .playback(track, position: Double(position) / 1000, isPlaying: playing)
    }
}

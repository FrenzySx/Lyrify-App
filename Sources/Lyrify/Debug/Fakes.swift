import AppKit
import Foundation
import LyrifyKit

/// A Spotify that plays whatever `reading` says, so snapshots and the self-test need no Spotify and no network.
final class FakeSpotify {
    var reading: SpotifyReading = .notRunning

    var seeks: [Double] = []

    func read() async -> SpotifyReading { reading }

    func seek(_ seconds: Double) async {
        seeks.append(seconds)
        if case let .playback(track, _, playing) = reading { reading = .playback(track, position: seconds, isPlaying: playing) }
    }
}

/// Cover downloads that need no network: "art" gives a small image, anything else fails.
final class FakeArtwork: @unchecked Sendable {
    private let lock = NSLock()
    private var addresses: [String] = []

    var calls: [String] { lock.withLock { addresses } }

    func fetch(_ address: String) async -> Data? {
        lock.withLock { addresses.append(address) }
        guard address.hasSuffix("/art") else { return nil }
        let image = NSImage(size: NSSize(width: 8, height: 8), flipped: false) { rect in
            NSColor.systemPurple.setFill()
            rect.fill()
            return true
        }
        return image.tiffRepresentation
    }
}

/// Settings that start empty and never touch the real ones.
func freshDefaults(_ name: String) -> UserDefaults {
    let defaults = UserDefaults(suiteName: "com.frenzysx.lyrify.\(name)")!
    defaults.removePersistentDomain(forName: "com.frenzysx.lyrify.\(name)")
    return defaults
}

/// Fake songs that differ by album, and the lyrics each one gets.
enum Fakes {
    nonisolated static let longLine = "Caught in a landslide, no escape from reality, open your eyes, look up to the skies and see"
    nonisolated static let lines = [
        LyricLine(time: 0, text: "Is this the real life?"),
        LyricLine(time: 10, text: "Is this just fantasy?"),
        LyricLine(time: 20, text: "Caught in a landslide, no escape from reality"),
    ]
    nonisolated static let middle = LyricWindow(lines: lines.map(\.text), index: 1)
    nonisolated static let first = LyricWindow(lines: lines.map(\.text), index: 0)
    nonisolated static let last = LyricWindow(lines: lines.map(\.text), index: 2)

    static let withLyrics = track(album: "Lyrics")
    static let withLongLine = track(album: "Long")
    nonisolated static let plainLines = (1...20).map { "Plain lyric line number \($0)" }
    static let plain = track(album: "Plain")
    static let withoutLyrics = track(album: "None")
    static let slow = track(album: "Slow")
    static let instrumental = track(album: "Instrumental")
    static let late = track(album: "Late")
    static let offline = track(album: "Offline")
    static let withArt = Track(title: "Bohemian Rhapsody", artist: "Queen", album: "Lyrics", duration: 355, id: "spotify:track:art", artworkURL: "https://fake.test/art")
    static let withBrokenArt = Track(title: "Bohemian Rhapsody", artist: "Queen", album: "Lyrics", duration: 355, id: "spotify:track:broken", artworkURL: "https://fake.test/broken")
    static let ad = Track(title: "Advertisement", artist: "Spotify", album: "Lyrics", duration: 30, id: "spotify:ad:fake")

    private static func track(album: String) -> Track {
        Track(title: "Bohemian Rhapsody", artist: "Queen", album: album, duration: 355)
    }

    nonisolated static func fetch(_ track: Track) async -> Lyrics? {
        switch track.album {
        case "Lyrics": return .synced(lines)
        case "Long": return .synced([LyricLine(time: 0, text: "Before"), LyricLine(time: 10, text: longLine), LyricLine(time: 20, text: "After")])
        case "Slow":
            try? await Task.sleep(for: .seconds(60))
            return Lyrics.none
        case "Late": return .synced([LyricLine(time: 10, text: "Is this the real life?")])
        case "Offline": return nil
        case "Plain": return .plain(plainLines)
        case "Instrumental": return .instrumental
        default: return Lyrics.none
        }
    }
}

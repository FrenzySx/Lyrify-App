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


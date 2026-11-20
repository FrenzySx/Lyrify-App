import Foundation

/// Found lyrics kept in one JSON file, the least recently used dropped past `limit`; a bad file counts as empty.
@MainActor
public final class LyricsCache {
    private struct Entry: Codable {
        var lyrics: Lyrics
        var used: Date
    }

    public static let defaultURL = URL.applicationSupportDirectory.appending(path: "Lyrify/lyrics.json")

    private let url: URL
    private let limit: Int
    private var entries: [String: Entry]
    public var count: Int { entries.count }

    public init(url: URL = LyricsCache.defaultURL, limit: Int = 500) {
        self.url = url
        self.limit = limit
        entries = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode([String: Entry].self, from: $0) } ?? [:]
    }

    /// Spotify updates a song's fields one by one, so a read mid-change can pair one song's id with another's title.
    public static func key(for track: Track) -> String {
        "\(track.id)|\(track.title)|\(track.artist)|\(track.album)|\(Int(track.duration.rounded()))"
    }

    public func lyrics(for track: Track) -> Lyrics? {
        let key = Self.key(for: track)
        guard var entry = entries[key] else { return nil }
        entry.used = Date()
        entries[key] = entry
        save()
        return entry.lyrics
    }

    /// Keeps found lyrics only; "none" is not worth keeping.
    public func store(_ lyrics: Lyrics, for track: Track) {
        guard lyrics != .none else { return }
        entries[Self.key(for: track)] = Entry(lyrics: lyrics, used: Date())
        let extra = entries.count - limit
        if extra > 0 {
            for key in entries.sorted(by: { $0.value.used < $1.value.used }).prefix(extra).map(\.key) { entries[key] = nil }
        }
        save()
    }

    public func clear() {
        entries = [:]
        save()
    }

    private func save() {
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(entries).write(to: url, options: .atomic)
    }
}

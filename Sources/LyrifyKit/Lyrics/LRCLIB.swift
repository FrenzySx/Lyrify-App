import Foundation

public enum LRCLIB {
    private struct Entry: Decodable {
        var duration: Double?
        var syncedLyrics: String?
        var plainLyrics: String?
        var instrumental: Bool?
    }

    public static func url(for track: Track) -> URL? {
        url("get", [
            "track_name": track.title,
            "artist_name": track.artist,
            "album_name": track.album,
            "duration": String(Int(track.duration.rounded())),
        ])
    }

    /// A looser lookup: the title without "- Remastered" or "(feat. …)", the first artist, no album, no length.
    public static func searchURL(for track: Track) -> URL? {
        url("search", ["track_name": plainTitle(track.title), "artist_name": firstArtist(track.artist)])
    }

    public static func plainTitle(_ title: String) -> String {
        let plain = title
            .replacing(/\s+-\s+.*$/, with: "")
            .replacing(/(?i)\s*[\(\[](feat\.|ft\.|with)\s[^\)\]]*[\)\]]/, with: "")
            .trimmingCharacters(in: .whitespaces)
        return plain.isEmpty ? title : plain
    }

    public static func firstArtist(_ artist: String) -> String {
        String(artist.split(separator: ", ").first ?? Substring(artist))
    }

    private static func lyrics(of entry: Entry) -> Lyrics {
        if let text = entry.syncedLyrics {
            let lines = LRC.parse(text)
            if !lines.isEmpty { return .synced(lines) }
        }
        if entry.instrumental == true { return .instrumental }
        let plain = (entry.plainLyrics ?? "").split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return plain.isEmpty ? .none : .plain(plain)
    }

    /// The lyrics in an LRCLIB response.
    public static func lyrics(from data: Data) -> Lyrics {
        guard let entry = try? JSONDecoder().decode(Entry.self, from: data) else { return .none }
        return lyrics(of: entry)
    }

    /// The lyrics from search results whose length is closest to the song's, at most 5 s off; synced beats instrumental beats plain.
    public static func best(from data: Data, duration: Double) -> Lyrics {
        let entries = (try? JSONDecoder().decode([Entry].self, from: data)) ?? []
        var best: (gap: Double, lyrics: Lyrics) = (.infinity, .none)
        for entry in entries {
            guard let length = entry.duration else { continue }
            let gap: Double = abs(length - duration)
            guard gap <= 5 else { continue }
            let found = lyrics(of: entry)
            if found.rank > best.lyrics.rank || (found.rank == best.lyrics.rank && gap < best.gap) { best = (gap, found) }
        }
        return best.lyrics
    }

    /// The lyrics for the song, nil when LRCLIB could not be reached.
    public static func fetch(_ track: Track) async -> Lyrics? {
        do {
            var found = Lyrics.none
            if let data = try await load(url(for: track)) { found = lyrics(from: data) }
            if case .synced = found { return found }
            guard let data = try await load(searchURL(for: track)) else { return found }
            let searched = best(from: data, duration: track.duration)
            return searched.rank > found.rank ? searched : found
        } catch {
            return nil
        }
    }

    private static func url(_ path: String, _ query: KeyValuePairs<String, String>) -> URL? {
        var parts = URLComponents(string: "https://lrclib.net/api/\(path)")
        parts?.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        return parts?.url
    }

    /// The body of a 200 reply, nil for any other answer; throws when the server is down, busy or unreachable.
    private static func load(_ url: URL?) async throws -> Data? {
        guard let url else { return nil }
        var request = URLRequest(url: url)
        request.setValue("Lyrify", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 429 || status >= 500 { throw URLError(.badServerResponse) }
        return status == 200 ? data : nil
    }
}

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

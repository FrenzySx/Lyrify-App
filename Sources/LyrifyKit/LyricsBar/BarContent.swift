import Foundation

/// Why the bar has no Line to show; each note has one text and one SF Symbol.
public enum BarNote: CaseIterable, Equatable, Sendable {
    case paused, looking, noLyrics, instrumental, offline, ad

    public var text: String {
        switch self {
        case .paused: "Paused"
        case .looking: "Looking for lyrics…"
        case .noLyrics: "No lyrics for this song"
        case .instrumental: "Instrumental"
        case .offline: "No connection. Trying again…"
        case .ad: "Lyrics return after the ad"
        }
    }

    public var symbol: String {
        switch self {
        case .paused: "pause"
        case .looking: "magnifyingglass"
        case .noLyrics: "text.badge.xmark"
        case .instrumental: "pianokeys"
        case .offline: "wifi.slash"
        case .ad: "megaphone"
        }
    }
}

public enum BarContent: Equatable, Sendable {
    case noSpotify
    case noPermission
    case nothingPlaying
    case song(Track, note: BarNote?)
    case line(LyricWindow, paused: Bool)
    case plain(Track, lines: [String])

    /// The words of the state: the Line itself, the title of a Song with no note yet, or the state's text.
    public var text: String {
        switch self {
        case .noSpotify: "Open Spotify to see lyrics"
        case .noPermission: "Lyrify needs permission to control Spotify. Allow it in System Settings under Privacy & Security > Automation."
        case .nothingPlaying: "Play a song in Spotify"
        case let .song(track, note): note?.text ?? track.label
        case let .line(window, _): window.current
        case .plain: "Synced lyrics not available"
        }
    }

    /// The SF Symbol before the text; none for a Line, a bare title, and the permission message.
    public var symbol: String? {
        switch self {
        case .noSpotify: "music.note"
        case .nothingPlaying: "play"
        case let .song(_, note): note?.symbol
        case .plain: "text.alignleft"
        case .noPermission, .line: nil
        }
    }

    /// What the bar shows for a Spotify reading, the song's lyrics, and whether the fetch is slow.
    public static func make(reading: SpotifyReading, lyrics: Lyrics, loading: Bool, slowLoading: Bool, offline: Bool, timing: Double = 0) -> BarContent {
        switch reading {
        case .notRunning: return .noSpotify
        case .noPermission: return .noPermission
        case .stopped: return .nothingPlaying
        case let .playback(track, position, isPlaying):
            if track.isAd { return .song(track, note: .ad) }
            if let window = LRC.window(in: lyrics.lines, at: position + timing) { return .line(window, paused: !isPlaying) }
            if loading, offline { return .song(track, note: .offline) }
            if loading { return .song(track, note: slowLoading ? .looking : nil) }
            switch lyrics {
            case .synced(let lines):
                if lines.isEmpty { return .song(track, note: .noLyrics) }
                return .song(track, note: isPlaying ? nil : .paused)
            case .plain(let lines): return .plain(track, lines: lines)
            case .instrumental: return .song(track, note: .instrumental)
            case .none: return .song(track, note: .noLyrics)
            }
        }
    }
}

import Foundation

/// What the menu bar icon says: lyrics are flowing, the Song is paused, or there is nothing to show.
public enum MenuBarStatus: CaseIterable, Equatable, Sendable {
    case playing, paused, idle

    public static func make(reading: SpotifyReading, lyrics: Lyrics) -> MenuBarStatus {
        guard case let .playback(track, _, isPlaying) = reading, !track.isAd else { return .idle }
        if !isPlaying { return .paused }
        switch lyrics {
        case .synced, .plain: return .playing
        case .instrumental, .none: return .idle
        }
    }

    public var symbol: String {
        switch self {
        case .playing: "music.note.list"
        case .paused: "pause"
        case .idle: "music.note.slash"
        }
    }

    public var text: String {
        switch self {
        case .playing: "Playing"
        case .paused: "Paused"
        case .idle: "No lyrics"
        }
    }
}

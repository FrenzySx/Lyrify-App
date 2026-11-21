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

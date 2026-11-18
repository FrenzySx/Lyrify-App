import Foundation

public struct Track: Equatable, Sendable {
    public var title: String
    public var artist: String
    public var album: String
    public var duration: Double
    public var id: String
    public var artworkURL: String

    public var label: String { "\(title) · \(artist)" }

    public var isAd: Bool { id.hasPrefix("spotify:ad:") }

    public init(title: String, artist: String, album: String, duration: Double, id: String = "", artworkURL: String = "") {
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.id = id
        self.artworkURL = artworkURL
    }
}

public enum SpotifyReading: Equatable, Sendable {
    case notRunning
    case noPermission
    case stopped
    case playback(Track, position: Double, isPlaying: Bool)
}

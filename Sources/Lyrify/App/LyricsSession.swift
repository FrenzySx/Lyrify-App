import AppKit
import LyrifyKit
import Observation

@Observable
final class LyricsSession {
    let loader: LyricsLoader
    private let store: BarStore
    private let read: @MainActor () async -> SpotifyReading
    private let seek: @MainActor (Double) async -> Void
    private let artworks: ArtworkCache
    private var artworkURL = ""
    private(set) var reading: SpotifyReading = .notRunning
    private(set) var artwork: NSImage?
    private(set) var coverTint: CoverTint?
    var lyricsCacheCleared = false
    private(set) var timings: Timings {
        didSet { store.timings = timings }
    }

    var content: BarContent {
        .make(reading: reading, lyrics: loader.lyrics, loading: loader.isLoading, slowLoading: loader.isSlow, offline: loader.isOffline, timing: timing)
    }

    var menuBarStatus: MenuBarStatus { .make(reading: reading, lyrics: loader.lyrics) }

    var isPlaying: Bool {
        if case .playback(_, _, true) = reading { true } else { false }
    }

    var current: Track? {
        if case let .playback(track, _, _) = reading { track } else { nil }
    }

    var track: Track? { current.flatMap { $0.isAd ? nil : $0 } }

    var timing: Double { track.map(timings.offset(for:)) ?? 0 }

    var canAdjustTiming: Bool { track != nil && !loader.lyrics.lines.isEmpty }

    init(store: BarStore, read: @escaping @MainActor () async -> SpotifyReading, seek: @escaping @MainActor (Double) async -> Void,
         loader: LyricsLoader, artworks: ArtworkCache) {
        self.artworks = artworks
        self.store = store
        self.read = read
        self.seek = seek
        self.loader = loader
        timings = store.timings

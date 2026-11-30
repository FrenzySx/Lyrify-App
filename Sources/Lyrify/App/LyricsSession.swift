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
    }

    func nudgeTiming(by delta: Double) {
        if let track, canAdjustTiming { timings.nudge(track, by: delta) }
    }

    func resetTiming() {
        if let track, canAdjustTiming { timings.reset(track) }
    }

    func clearLyricsCache() {
        loader.clearCache()
        lyricsCacheCleared = true
    }

    /// Plays from a Line of synced lyrics, then reads Spotify again so the strip moves at once.
    func play(from line: Int) async {
        guard let time = loader.lyrics.seekTime(line: line, timing: timing) else { return }
        await seek(time)
        await refresh()
    }

    private func loadArtwork(_ url: String) {
        guard url != artworkURL else { return }
        artworkURL = url
        artwork = nil
        coverTint = nil
        guard !url.isEmpty else { return }
        Task {
            let data = await artworks.data(for: url)
            guard artworkURL == url else { return }
            artwork = data.flatMap(NSImage.init(data:))
            coverTint = artwork?.averageColor.map(CoverTint.init(average:))
        }
    }

    func refresh() async {
        let next = await read()
        if next != reading { reading = next }
        loadArtwork(current?.artworkURL ?? "")
        if case let .playback(track, _, _) = next, !track.isAd {
            Task { await loader.load(track) }
        } else {
            loader.reset()
        }
    }
}

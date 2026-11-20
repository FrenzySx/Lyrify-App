import Foundation
import Observation

@MainActor
@Observable
public final class LyricsLoader {
    public private(set) var lyrics = Lyrics.none
    public private(set) var isLoading = false
    public private(set) var isSlow = false
    public private(set) var isOffline = false
    private var track: Track?
    private let fetch: @Sendable (Track) async -> Lyrics?
    private let cache: LyricsCache?
    private let slowAfter: Duration
    private let retryAfter: Duration

    public init(slowAfter: Duration = .milliseconds(500), retryAfter: Duration = .seconds(5), cache: LyricsCache? = nil,
                fetch: @escaping @Sendable (Track) async -> Lyrics? = LRCLIB.fetch) {
        self.slowAfter = slowAfter
        self.retryAfter = retryAfter
        self.cache = cache
        self.fetch = fetch
    }

    /// Loads lyrics for a song, trying again while the source is unreachable; a reply for an earlier song never wins.
    public func load(_ next: Track) async {
        guard next != track else { return }
        track = next
        isSlow = false
        isOffline = false
        if let cached = cache?.lyrics(for: next) {
            lyrics = cached
            isLoading = false

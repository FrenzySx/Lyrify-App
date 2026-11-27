import Testing
@testable import LyrifyKit

private let song = Track(title: "Song", artist: "Artist", album: "Album", duration: 200)
private let ad = Track(title: "Advertisement", artist: "Spotify", album: "", duration: 30, id: "spotify:ad:1")
private let lines = [LyricLine(time: 10, text: "one"), LyricLine(time: 20, text: "two")]

@Test func barShowsWhatSpotifyAndLyricsAllow() {
    func make(_ reading: SpotifyReading, _ lyrics: Lyrics = .none, loading: Bool = false, slow: Bool = false, offline: Bool = false) -> BarContent {
        .make(reading: reading, lyrics: lyrics, loading: loading, slowLoading: slow, offline: offline)
    }
    #expect(make(.notRunning) == .noSpotify)
    #expect(make(.noPermission) == .noPermission)
    #expect(make(.playback(song, position: 2, isPlaying: true), .instrumental) == .song(song, note: .instrumental))
    #expect(make(.playback(ad, position: 2, isPlaying: true), .synced(lines)) == .song(ad, note: .ad))
    #expect(!song.isAd && !Track(title: "a", artist: "b", album: "c", duration: 1, id: "spotify:local:x").isAd)
    #expect(make(.stopped) == .nothingPlaying)
    #expect(make(.playback(song, position: 12, isPlaying: true), .synced(lines)) == .line(LyricWindow(lines: ["one", "two"], index: 0), paused: false))
    #expect(make(.playback(song, position: 12, isPlaying: false), .synced(lines)) == .line(LyricWindow(lines: ["one", "two"], index: 0), paused: true))
    #expect(make(.playback(song, position: 2, isPlaying: true), .plain(["a", "b"])) == .plain(song, lines: ["a", "b"]))
    #expect(make(.playback(song, position: 90, isPlaying: false), .plain(["a"])) == .plain(song, lines: ["a"]))
    #expect(make(.playback(song, position: 2, isPlaying: true), .synced(lines)) == .song(song, note: nil))
    #expect(make(.playback(song, position: 2, isPlaying: true)) == .song(song, note: .noLyrics))
    #expect(make(.playback(song, position: 2, isPlaying: true), loading: true) == .song(song, note: nil))
    #expect(make(.playback(song, position: 2, isPlaying: true), loading: true, slow: true) == .song(song, note: .looking))
    #expect(make(.playback(song, position: 2, isPlaying: true), loading: true, slow: true, offline: true) == .song(song, note: .offline))
    #expect(make(.playback(song, position: 2, isPlaying: false), .synced(lines)) == .song(song, note: .paused))
    #expect(make(.playback(song, position: 2, isPlaying: true), .synced([])) == .song(song, note: .noLyrics))
}

@Test func everyStateHasTextAndTheTableMatchesTheStory() {
    let window = LyricWindow(lines: ["one"], index: 0)
    var all: [BarContent] = [.noSpotify, .noPermission, .nothingPlaying, .song(song, note: nil), .line(window, paused: false),
                             .plain(song, lines: ["a"])]
    all += BarNote.allCases.map { .song(song, note: $0) }
    for content in all {
        #expect(!content.text.isEmpty)
        #expect(content.symbol?.isEmpty != true)
    }
    #expect(all.dropFirst(6).allSatisfy { $0.symbol != nil })
    let table: [(BarContent, String, String?)] = [
        (.noSpotify, "Open Spotify to see lyrics", "music.note"),
        (.nothingPlaying, "Play a song in Spotify", "play"),
        (.song(song, note: .paused), "Paused", "pause"),
        (.song(song, note: .looking), "Looking for lyrics…", "magnifyingglass"),
        (.song(song, note: .noLyrics), "No lyrics for this song", "text.badge.xmark"),
        (.song(song, note: .instrumental), "Instrumental", "pianokeys"),
        (.song(song, note: .offline), "No connection. Trying again…", "wifi.slash"),
        (.song(song, note: .ad), "Lyrics return after the ad", "megaphone"),
        (.plain(song, lines: []), "Synced lyrics not available", "text.alignleft"),
        (.song(song, note: nil), "Song · Artist", nil),
    ]
    for (content, text, symbol) in table {
        #expect(content.text == text)
        #expect(content.symbol == symbol)
    }
}

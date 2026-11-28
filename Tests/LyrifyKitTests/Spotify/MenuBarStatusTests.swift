import Testing
@testable import LyrifyKit

struct MenuBarStatusTests {
    private let song = Track(title: "A", artist: "B", album: "C", duration: 100, id: "spotify:track:1")
    private let ad = Track(title: "Ad", artist: "Spotify", album: "", duration: 30, id: "spotify:ad:1")
    private let synced = Lyrics.synced([LyricLine(time: 0, text: "x")])

    @Test func playingWithLyricsFlows() {
        #expect(MenuBarStatus.make(reading: .playback(song, position: 1, isPlaying: true), lyrics: synced) == .playing)
        #expect(MenuBarStatus.make(reading: .playback(song, position: 1, isPlaying: true), lyrics: .plain(["x"])) == .playing)
    }

    @Test func pausedIsPaused() {
        #expect(MenuBarStatus.make(reading: .playback(song, position: 1, isPlaying: false), lyrics: synced) == .paused)
    }

    @Test func nothingToShowIsIdle() {
        #expect(MenuBarStatus.make(reading: .playback(song, position: 1, isPlaying: true), lyrics: .none) == .idle)
        #expect(MenuBarStatus.make(reading: .playback(song, position: 1, isPlaying: true), lyrics: .instrumental) == .idle)
        #expect(MenuBarStatus.make(reading: .playback(ad, position: 1, isPlaying: true), lyrics: synced) == .idle)
        #expect(MenuBarStatus.make(reading: .notRunning, lyrics: .none) == .idle)
        #expect(MenuBarStatus.make(reading: .noPermission, lyrics: .none) == .idle)
        #expect(MenuBarStatus.make(reading: .stopped, lyrics: .none) == .idle)
    }

    @Test func everyStatusHasASymbolAndAText() {
        #expect(MenuBarStatus.allCases.allSatisfy { !$0.symbol.isEmpty && !$0.text.isEmpty })
        #expect(Set(MenuBarStatus.allCases.map(\.symbol)).count == 3)
    }
}

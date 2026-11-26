import Testing
@testable import LyrifyKit

private let withID = Track(title: "Song", artist: "Artist", album: "Album", duration: 200, id: "spotify:track:1")
private let local = Track(title: "Song", artist: "Artist", album: "Album", duration: 200)
private let lines = [LyricLine(time: 10, text: "one"), LyricLine(time: 20, text: "two")]

@Test func timingKeyIsTheSpotifyIdOrTitleAndArtist() {
    #expect(Timings.key(for: withID) == "spotify:track:1")
    #expect(Timings.key(for: local) == "Song|Artist")
}

@Test func timingIsKeptPerSongAndRemovedAtZero() {
    var timings = Timings()
    timings.nudge(withID, by: Timings.step)
    timings.nudge(withID, by: Timings.step)
    timings.nudge(local, by: -Timings.step)
    #expect(timings.offset(for: withID) == 1)
    #expect(timings.offset(for: local) == -0.5)
    timings.nudge(withID, by: -1)
    #expect(timings.offsets == ["Song|Artist": -0.5])
    timings.reset(local)
    #expect(timings.offsets.isEmpty)
}

@Test func timingLabelShowsTheSign() {
    #expect(Timings.label(1) == "+1.0 s")
    #expect(Timings.label(-0.5) == "-0.5 s")
}

@Test func timingMovesTheLineEarlierAndSeekAgrees() {
    func make(_ position: Double, _ timing: Double) -> BarContent {
        .make(reading: .playback(local, position: position, isPlaying: true), lyrics: .synced(lines),
              loading: false, slowLoading: false, offline: false, timing: timing)
    }
    #expect(make(9.5, 0) == .song(local, note: nil))
    #expect(make(9.5, 0.5) == .line(LyricWindow(lines: ["one", "two"], index: 0), paused: false))
    #expect(make(19.5, -1) == .line(LyricWindow(lines: ["one", "two"], index: 0), paused: false))
    #expect(Lyrics.synced(lines).seekTime(line: 1, timing: 0.5) == 19.5)
    #expect(Lyrics.synced(lines).seekTime(line: 1, timing: -1) == 21)
    #expect(Lyrics.synced(lines).seekTime(line: 0, timing: 15) == 0)
    #expect(Lyrics.synced(lines).seekTime(line: 1) == 20)
}

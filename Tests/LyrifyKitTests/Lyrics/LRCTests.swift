import Testing
@testable import LyrifyKit

private let lines = [LyricLine(time: 10, text: "one"), LyricLine(time: 20, text: "two")]

@Test func parsesSortedLines() {
    let parsed = LRC.parse("[00:20.50] two\n[00:10.00] one\n")
    #expect(parsed == [LyricLine(time: 10, text: "one"), LyricLine(time: 20.5, text: "two")])
}

@Test func skipsEmptyAndMalformedLines() {
    let parsed = LRC.parse("[00:05.00]\n[xx:yy] bad\nno tag\n[01:00.00] ok\n[ar:Someone]")
    #expect(parsed == [LyricLine(time: 60, text: "ok")])
}

@Test func repeatedTimestampsMakeOneLineEach() {
    #expect(LRC.parse("[00:01.00][00:05.00] chorus").count == 2)
}

@Test func windowFollowsPosition() {
    let three = lines + [LyricLine(time: 30, text: "three")]
    let strip = ["one", "two", "three"]
    #expect(LRC.window(in: three, at: 5) == nil)
    #expect(LRC.window(in: three, at: 10) == LyricWindow(lines: strip, index: 0))
    #expect(LRC.window(in: three, at: 19.9)?.current == "one")
    #expect(LRC.window(in: three, at: 25) == LyricWindow(lines: strip, index: 1))
    #expect(LRC.window(in: three, at: 25)?.current == "two")
    #expect(LRC.window(in: three, at: 20)?.index == 1)
    #expect(LRC.window(in: three, at: 500) == LyricWindow(lines: strip, index: 2))
}

@Test func seekTimeIsTheLineTimeOnlyForSyncedLyrics() {
    let synced = Lyrics.synced([LyricLine(time: 3, text: "a"), LyricLine(time: 9.5, text: "b")])
    #expect(synced.seekTime(line: 1) == 9.5)
    #expect(synced.seekTime(line: 2) == nil)
    #expect(Lyrics.plain(["a"]).seekTime(line: 0) == nil)
    #expect(Lyrics.instrumental.seekTime(line: 0) == nil)
}

import Testing
@testable import LyrifyKit

private let song = Track(title: "Song", artist: "Artist", album: "Album", duration: 200)

@MainActor
@Test func slowReplyForAnEarlierSongNeverWins() async {
    let other = Track(title: "Other", artist: "Artist", album: "Album", duration: 100)
    let loader = LyricsLoader(slowAfter: .seconds(10)) { track in
        if track == song { try? await Task.sleep(for: .milliseconds(200)) }
        return .synced([LyricLine(time: 0, text: track.title)])
    }
    async let first: Void = loader.load(song)
    try? await Task.sleep(for: .milliseconds(20))
    await loader.load(other)
    await first
    #expect(loader.lyrics.lines.map(\.text) == ["Other"])
    #expect(!loader.isLoading)
}

@MainActor
@Test func unreachableSourceIsTriedAgain() async {
    let attempts = Counter()
    let loader = LyricsLoader(retryAfter: .milliseconds(10)) { _ in
        await attempts.next() < 3 ? nil : .synced([LyricLine(time: 0, text: "hi")])
    }
    await loader.load(song)
    #expect(loader.lyrics.lines.map(\.text) == ["hi"])
    #expect(await attempts.count == 3)
}

@MainActor
@Test func loaderIsOfflineWhileTheSourceIsUnreachable() async {
    let attempts = Counter()

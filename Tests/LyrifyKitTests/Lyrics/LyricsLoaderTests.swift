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
    let loader = LyricsLoader(retryAfter: .milliseconds(300)) { _ in
        await attempts.next() < 2 ? nil : .synced([LyricLine(time: 0, text: "hi")])
    }
    async let done: Void = loader.load(song)
    try? await Task.sleep(for: .milliseconds(50))
    #expect(loader.isOffline)
    #expect(loader.isLoading)
    await done
    #expect(!loader.isOffline)
}

@MainActor
@Test func resetAndANewSongClearOffline() async {
    let loader = LyricsLoader(retryAfter: .seconds(10)) { _ in nil }
    let task = Task { await loader.load(song) }
    try? await Task.sleep(for: .milliseconds(20))
    #expect(loader.isOffline)
    loader.reset()
    #expect(!loader.isOffline)
    task.cancel()
}

@MainActor
@Test func instrumentalReplyIsKept() async {
    let loader = LyricsLoader { _ in .instrumental }
    await loader.load(song)
    #expect(loader.lyrics == .instrumental)
    #expect(!loader.isLoading)
}

private actor Counter {
    var count = 0
    func next() -> Int { count += 1; return count }
}

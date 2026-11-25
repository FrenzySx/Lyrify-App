import Foundation
import Testing
@testable import LyrifyKit

private let song = Track(title: "Song", artist: "Artist", album: "Album", duration: 200)
private let synced = Lyrics.synced([LyricLine(time: 1, text: "hi")])

private func tempURL() -> URL {
    FileManager.default.temporaryDirectory.appending(path: "lyrify-test-\(UUID().uuidString)/lyrics.json")
}

private func track(_ id: String) -> Track { Track(title: id, artist: "a", album: "b", duration: 1, id: id) }

@MainActor
@Test func cacheKeepsFoundLyricsOnDisk() {
    let url = tempURL()
    let cache = LyricsCache(url: url)
    cache.store(synced, for: song)
    cache.store(.plain(["a"]), for: track("p"))
    cache.store(.instrumental, for: track("i"))
    cache.store(.none, for: track("n"))
    let again = LyricsCache(url: url)
    #expect(again.count == 3)
    #expect(again.lyrics(for: song) == synced)
    #expect(again.lyrics(for: track("p")) == .plain(["a"]))
    #expect(again.lyrics(for: track("i")) == .instrumental)
    #expect(again.lyrics(for: track("n")) == nil)
}

@MainActor
@Test func cacheKeyIsTheSpotifyIdAndTheMetadata() {
    let withID = Track(title: "Song", artist: "Artist", album: "Album", duration: 200, id: "spotify:track:1")
    #expect(LyricsCache.key(for: withID) == "spotify:track:1|Song|Artist|Album|200")
    #expect(LyricsCache.key(for: song) == "|Song|Artist|Album|200")
    let midChange = Track(title: "Other", artist: "Artist", album: "Album", duration: 180, id: "spotify:track:1")
    #expect(LyricsCache.key(for: midChange) != LyricsCache.key(for: withID))
}

@MainActor
@Test func cachedSongIsNotFetchedAgain() async {
    let cache = LyricsCache(url: tempURL())
    let fetches = Fetches()
    let first = LyricsLoader(cache: cache) { _ in await fetches.next(); return synced }
    await first.load(song)
    let second = LyricsLoader(cache: cache) { _ in await fetches.next(); return nil }
    await second.load(song)
    #expect(second.lyrics == synced)
    #expect(!second.isLoading)
    #expect(await fetches.count == 1)
}

@MainActor
@Test func noLyricsAndUnreachableAreNotCached() async {
    let cache = LyricsCache(url: tempURL())
    let loader = LyricsLoader(cache: cache) { _ in Lyrics.none }
    await loader.load(song)
    #expect(cache.count == 0)
}

@MainActor
@Test func cacheDropsTheLeastRecentlyUsedPastTheLimit() {
    let cache = LyricsCache(url: tempURL(), limit: 3)
    for id in ["a", "b", "c"] {
        cache.store(.instrumental, for: track(id))
        Thread.sleep(forTimeInterval: 0.002)
    }
    _ = cache.lyrics(for: track("a"))
    Thread.sleep(forTimeInterval: 0.002)
    cache.store(.instrumental, for: track("d"))
    #expect(cache.count == 3)
    #expect(cache.lyrics(for: track("b")) == nil)
    #expect(cache.lyrics(for: track("a")) == .instrumental)
}

@MainActor
@Test func corruptCacheFileStartsEmpty() throws {
    let url = tempURL()
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data("not json {".utf8).write(to: url)
    let cache = LyricsCache(url: url)
    #expect(cache.count == 0)
    cache.store(synced, for: song)
    #expect(LyricsCache(url: url).lyrics(for: song) == synced)
}

@MainActor
@Test func clearEmptiesTheCacheAndTheFile() {
    let url = tempURL()
    let cache = LyricsCache(url: url)
    cache.store(synced, for: song)
    cache.clear()
    #expect(cache.count == 0)
    #expect(LyricsCache(url: url).count == 0)
}

private actor Fetches {
    var count = 0
    func next() { count += 1 }
}

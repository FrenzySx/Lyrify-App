import Foundation
import Testing
@testable import LyrifyKit

private let song = Track(title: "Song", artist: "Artist", album: "Album", duration: 200)

@Test func lrclibURLCarriesTheTrack() {
    let url = LRCLIB.url(for: song)?.absoluteString ?? ""
    #expect(url.contains("track_name=Song"))
    #expect(url.contains("artist_name=Artist"))
    #expect(url.contains("album_name=Album"))
    #expect(url.contains("duration=200"))
}

@Test func lrclibResponseWithoutSyncedLyricsIsNone() {
    #expect(LRCLIB.lyrics(from: Data(#"{"syncedLyrics":null}"#.utf8)) == .none)
    #expect(LRCLIB.lyrics(from: Data("not json".utf8)) == .none)
    #expect(LRCLIB.lyrics(from: Data(#"{"syncedLyrics":"[00:01.00] hi"}"#.utf8)) == .synced([LyricLine(time: 1, text: "hi")]))
}

@Test func lrclibMarksInstrumentalSongs() {
    #expect(LRCLIB.lyrics(from: Data(#"{"instrumental":true,"syncedLyrics":null}"#.utf8)) == .instrumental)
    #expect(LRCLIB.lyrics(from: Data(#"{"instrumental":false,"syncedLyrics":null}"#.utf8)) == .none)
    #expect(LRCLIB.lyrics(from: Data(#"{"instrumental":true,"syncedLyrics":"[00:01.00] hi"}"#.utf8)) == .synced([LyricLine(time: 1, text: "hi")]))
}

@Test func searchUsesThePlainTitleAndTheFirstArtist() {
    #expect(LRCLIB.plainTitle("Under Pressure - Remastered 2011") == "Under Pressure")
    #expect(LRCLIB.plainTitle("Stay (with Justin Bieber)") == "Stay")
    #expect(LRCLIB.plainTitle("Song [feat. Someone]") == "Song")
    #expect(LRCLIB.plainTitle("(Untitled)") == "(Untitled)")
    #expect(LRCLIB.firstArtist("Queen, David Bowie") == "Queen")
    #expect(LRCLIB.firstArtist("Simon & Garfunkel") == "Simon & Garfunkel")
    let url = LRCLIB.searchURL(for: Track(title: "Song - Live", artist: "A, B", album: "X", duration: 1))?.absoluteString ?? ""
    #expect(url.contains("/api/search") && url.contains("track_name=Song&") && url.hasSuffix("artist_name=A"))
}

@Test func searchPicksTheClosestSyncedLengthWithinFiveSeconds() {
    let data = Data(#"""
    [{"duration":200,"syncedLyrics":null},
     {"duration":204,"syncedLyrics":"[00:01.00] four"},
     {"duration":201,"syncedLyrics":"[00:01.00] one"},
     {"duration":260,"syncedLyrics":"[00:01.00] far"}]
    """#.utf8)
    #expect(LRCLIB.best(from: data, duration: 200) == .synced([LyricLine(time: 1, text: "one")]))
    #expect(LRCLIB.best(from: data, duration: 250) == .none)
    #expect(LRCLIB.best(from: Data("[]".utf8), duration: 200) == .none)
}

@Test func searchFindsAnInstrumentalEntryWhenNothingIsSynced() {
    let data = Data(#"""
    [{"duration":200,"instrumental":false,"syncedLyrics":null},
     {"duration":201,"instrumental":true,"syncedLyrics":null}]
    """#.utf8)
    #expect(LRCLIB.best(from: data, duration: 200) == .instrumental)
    #expect(LRCLIB.best(from: data, duration: 300) == .none)
}

@Test func plainLyricsAreTrimmedAndSkipEmptyLines() {
    let data = Data(#"{"syncedLyrics":null,"plainLyrics":"  one \n\n two\n   \n"}"#.utf8)
    #expect(LRCLIB.lyrics(from: data) == .plain(["one", "two"]))
    #expect(LRCLIB.lyrics(from: Data(#"{"plainLyrics":"\n  \n"}"#.utf8)) == .none)
    #expect(LRCLIB.lyrics(from: Data(#"{"plainLyrics":"x","syncedLyrics":"[00:01.00] hi"}"#.utf8)) == .synced([LyricLine(time: 1, text: "hi")]))
    #expect(LRCLIB.lyrics(from: Data(#"{"plainLyrics":"x","instrumental":true}"#.utf8)) == .instrumental)
}

@Test func searchPrefersSyncedThenInstrumentalThenClosestPlain() {
    let plain = Data(#"""
    [{"duration":204,"plainLyrics":"far"},
     {"duration":201,"plainLyrics":"near"},
     {"duration":260,"plainLyrics":"out"}]
    """#.utf8)
    #expect(LRCLIB.best(from: plain, duration: 200) == .plain(["near"]))
    let mixed = Data(#"""
    [{"duration":200,"plainLyrics":"p"},
     {"duration":203,"syncedLyrics":"[00:01.00] s"}]
    """#.utf8)
    #expect(LRCLIB.best(from: mixed, duration: 200) == .synced([LyricLine(time: 1, text: "s")]))
    let instrumental = Data(#"[{"duration":200,"plainLyrics":"p"},{"duration":203,"instrumental":true}]"#.utf8)
    #expect(LRCLIB.best(from: instrumental, duration: 200) == .instrumental)
}

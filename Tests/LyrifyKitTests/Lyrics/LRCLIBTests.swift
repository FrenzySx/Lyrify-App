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

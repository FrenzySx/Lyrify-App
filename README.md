# Lyrify

A macOS menu bar app that shows live, synced lyrics for the song playing in the Spotify desktop app, in a small floating window called the Lyrics Bar.

> [!NOTE]
> This repository's history was published gradually with GitHub-Larper. Commit dates reflect the publishing schedule, not the original development time.

Personal project. No account, no API key.

## Features

- Synced lyrics as a strip: all Lines of the song slide past a fixed focus, and the current Line is highlighted.
- Plain lyrics fallback: when a song has no synced lyrics, the unsynced text is shown and can be scrolled.
- Lyrics cache: found lyrics are kept on disk for up to 500 songs, so they show at once and work offline. Clear it in Settings.
- Click a Line to play Spotify from there.
- Per-song Timing: Show Lyrics Earlier or Later in the menu moves a song's lyrics in half-second steps. Reset Timing undoes it.
- Clear states: the bar says when Spotify is closed, nothing is playing, the song is paused, lyrics are loading, offline, missing, instrumental, or when an ad is playing.
- Click-Through: clicks pass through the bar to the app below.
- Drag the bar anywhere. Lock Position in the menu (next to Click-Through) keeps it where it is. The bar remembers its place and comes back onto a screen if the screens change.
- Song info and Cover Tint: hover the bar to see the cover, title and artist. The current Line takes a soft color from the cover.
- Menu bar status icon: shows whether lyrics are playing, the song is paused, or there are no lyrics.
- Hide When Spotify Is Closed: the bar fades out while Spotify is not running and returns when it opens.
- Global shortcut Control-Option-Command-L shows or hides the bar from any app. It can be changed in Settings.
- Open at Login.
- Settings: Appearance (Automatic, Light, Dark), Font, Text Size, Glass, and the options above.
- Welcome: a short window on the first launch, also in the menu.
- Respects Reduce Motion and Reduce Transparency.

## Requirements

- macOS 26
- The Spotify desktop app

## Install and build

```sh
./build.sh --open
```

This builds a release copy, installs it to `~/Applications/Lyrify.app`, quits the running copy and opens the new one. Without `--open` it only installs. `--debug` makes a debug build.

Building needs the Swift 6.2 toolchain that ships with Xcode for macOS 26.

## First run

Lyrify reads the current song from Spotify with AppleScript. The first time, macOS asks whether Lyrify may control Spotify. Choose OK. If you said no, allow it under System Settings > Privacy & Security > Automation, or press Open System Settings in the bar.

Lyrify has no Dock icon. Use the icon in the menu bar.

## Shortcut

Control-Option-Command-L shows or hides the Lyrics Bar in any app. Change it in Settings under Show or Hide Lyrics.

## Known limits

- Only the Spotify desktop app. Apple Music and other players are not supported.
- Lyrics come from LRCLIB, which does not have every song. Some songs show no lyrics.
- The build is signed ad hoc unless you have an Apple Development certificate, so macOS may ask for the Automation permission again after a build.

## Privacy

- No account, no login, no Spotify API key, no analytics.
- Lyrify makes only two kinds of network requests: lyrics lookups to [LRCLIB](https://lrclib.net) (song title, artist, album and length) and downloads of the current cover image from the address Spotify gives.
- Settings, Timing and the lyrics cache stay on your Mac (`UserDefaults` and `~/Library/Application Support/Lyrify/lyrics.json`).

## Project structure

Code is grouped by feature, not by file type.

```text
Sources/Lyrify/              the app (SwiftUI, AppKit)
  App/                       app entry point, the controller, the lyrics session and the bar window
  Features/
    MenuBar/                 the menu bar menu
    LyricsBar/               the floating bar: panel, view, line strip and saved bar state
    Settings/                the Settings window
    Spotify/                 reading and seeking Spotify, cover color
    Welcome/                 the first-launch window
  Debug/                     self-test and snapshot mode (for development)
Sources/LyrifyKit/           logic with no UI, so tests can run it
  Spotify/                   Track, cover cache, Cover Tint, menu bar status
  Lyrics/                    LRC parsing, LRCLIB client, lyrics, cache, loader, Timing
  LyricsBar/                 what the bar shows for a given state, and where it sits
  Settings/                  how the bar looks and is measured
Tests/LyrifyKitTests/        unit tests, same folders as LyrifyKit
tools/
  icon/                      build and review the app icon
  verify/                    self-test and snapshot scripts
Icon/                        app icon source
```

See `ARCHITECTURE.md` for how the parts fit together.

## License

MIT. See `LICENSE`.

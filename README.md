<p align="center"><img src="assets/icon.png" width="128" alt="Lyrify icon"></p>

# Lyrify

Lyrify is a macOS menu bar app that shows synced lyrics for the song playing in Spotify, in a small floating bar.

![Lyrics Bar](assets/bar.png)

## Features

- Synced lyrics with the current line highlighted
- Click a line to jump there, or shift lyric timing per song
- Offline cache, click-through, lockable position
- Themes, fonts, text size and a global shortcut

![Settings](assets/settings.png)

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

- Works only with the Spotify desktop app.
- Some songs have no lyrics on LRCLIB.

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

## License

MIT. See `LICENSE`.

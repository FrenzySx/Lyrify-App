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


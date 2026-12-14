import AppKit
import LyrifyKit

/// Self-test for agents: runs the app's real code against a fake Spotify and fake lyrics, plus
/// a few live checks, prints PASS or FAIL per check, and quits with exit code 0 or 1 (tools/verify/selftest.sh).
/// Add a check for every story with logic.
@MainActor
enum SelfTest {
    static var requested: Bool { CommandLine.arguments.contains("--selftest") }
    static var exitCode: Int32 = 0
    private static var failures = 0
    private static var count = 0

    static func run() {
        setvbuf(stdout, nil, _IOLBF, 0)
        let spotify = FakeSpotify()
        let defaults = freshDefaults("selftest")
        let cache = LyricsCache(url: FileManager.default.temporaryDirectory.appending(path: "lyrify-selftest-\(UUID().uuidString).json"))
        let art = FakeArtwork()
        let artworks = ArtworkCache(fetch: art.fetch)
        func makeController() -> AppController {
            AppController(read: spotify.read, seek: spotify.seek, loader: LyricsLoader(slowAfter: .milliseconds(300), cache: cache, fetch: Fakes.fetch), artworks: artworks, defaults: defaults)
        }
        let controller = makeController()
        controller.bar.showBar()
        Task {
            try? await Task.sleep(for: .seconds(0.5))
            let panel = controller.bar.panel

            check("the app has no Dock icon", NSApp.activationPolicy() == .accessory)
            check("the Lyrics Bar is shown", panel.isVisible)
            controller.bar.toggleBar()
            check("Hide Lyrics hides the Lyrics Bar", !panel.isVisible)
            controller.bar.toggleBar()
            check("Show Lyrics shows the Lyrics Bar", panel.isVisible)
            check("the Lyrics Bar floats", panel.level == .floating)
            check("the Lyrics Bar never takes focus", !panel.canBecomeKey && !panel.canBecomeMain)
            check("the Lyrics Bar is on every Space and over full-screen apps",
                  panel.collectionBehavior.contains(.canJoinAllSpaces) && panel.collectionBehavior.contains(.fullScreenAuxiliary))
            check("Cmd-Tab does not list the Lyrics Bar", panel.collectionBehavior.contains(.ignoresCycle))

            panel.setFrameOrigin(NSPoint(x: 99_999, y: 99_999))
            check("the Lyrics Bar cannot be dropped off every screen",
                  BarPlacement.isOnScreen(panel.frame, screens: NSScreen.screens.map(\.visibleFrame)))
            panel.setFrameOrigin(NSPoint(x: -99_999, y: -99_999))
            check("the Lyrics Bar cannot be dropped off every screen, any side",
                  BarPlacement.isOnScreen(panel.frame, screens: NSScreen.screens.map(\.visibleFrame)))
            panel.anchor = CGPoint(x: 90_000, y: 90_000)
            panel.screensChanged()
            check("a screen change brings a Lyrics Bar left off every screen back",
                  BarPlacement.isOnScreen(panel.frame, screens: NSScreen.screens.map(\.visibleFrame)))
            let home = NSScreen.screens[0].visibleFrame
            let from = NSPoint(x: home.midX, y: home.midY)
            let to = NSPoint(x: from.x + 50, y: from.y + 30)
            panel.setFrameOrigin(NSPoint(x: home.midX - 280, y: home.midY - 36))
            let start = panel.frame.origin
            check("Lock Position is off at launch", !makeController().bar.locked)
            controller.bar.drag(to: from)
            controller.bar.drag(to: to)
            check("the accent border shows while a drag is in progress", controller.bar.dragging)
            controller.bar.endDrag()
            check("the accent border goes away after the drag", !controller.bar.dragging)
            check("dragging moves the Lyrics Bar with the pointer by default",
                  panel.frame.origin == NSPoint(x: start.x + 50, y: start.y + 30))
            let moved = panel.frame.origin
            controller.bar.locked = true
            controller.bar.drag(to: from)
            controller.bar.drag(to: to)
            controller.bar.endDrag()
            check("dragging does nothing while Lock Position is on", panel.frame.origin == moved && !controller.bar.dragging)
            check("Lock Position stays after a restart", makeController().bar.locked)
            controller.bar.locked = false
            check("Lock Position off after a restart when turned off", !makeController().bar.locked)
            check("Click-Through is off at launch and the bar takes the mouse", !makeController().bar.clickThrough && !panel.ignoresMouseEvents)
            controller.bar.clickThrough = true
            check("Click-Through makes the bar ignore the mouse", panel.ignoresMouseEvents)
            check("Click-Through stays after a restart", makeController().bar.clickThrough)
            controller.bar.locked = true
            check("Click-Through still ignores the mouse with Lock Position on", panel.ignoresMouseEvents)
            controller.bar.locked = false
            check("Click-Through still ignores the mouse with Lock Position off", panel.ignoresMouseEvents)
            controller.bar.hovering = true
            controller.bar.clickThrough = false
            controller.bar.clickThrough = true
            check("Click-Through clears the hover", !controller.bar.hovering)
            controller.bar.clickThrough = false
            check("Click-Through off gives the mouse back", !panel.ignoresMouseEvents)
            check("the hide button is not shown until the pointer is over the bar", !makeController().bar.hovering)

            let visible = NSScreen.screens.map(\.visibleFrame)
            let spot = NSPoint(x: visible[0].minX + 123, y: visible[0].minY + 234)
            panel.setFrameOrigin(spot)
            func near(_ a: CGPoint, _ b: CGPoint) -> Bool { abs(a.x - b.x) <= 1 && abs(a.y - b.y) <= 1 }
            @MainActor func middle(_ p: NSPanel) -> CGPoint { CGPoint(x: p.frame.midX, y: p.frame.midY) }
            check("the Lyrics Bar comes back where it was left", near(middle(makeController().bar.panel), middle(panel)))
            BarStore(defaults: defaults).center = CGPoint(x: 90_000, y: 90_000)
            check("a saved spot on no screen falls back to the default spot",
                  makeController().bar.panel.frame == BarPlacement.defaultFrame(size: LyricsPanel.initialSize, screen: visible[0]))
            let centre = middle(panel)
            for size in [CGSize(width: 333, height: 77), CGSize(width: 201, height: 91), CGSize(width: 480, height: 75)] {
                panel.setContentSize(size)
            }
            check("resizing the Lyrics Bar many times keeps its centre", near(middle(panel), centre))
            panel.setFrameOrigin(spot)
            controller.bar.openSettings()
            let settings = controller.bar.settingsWindow
            check("Settings… opens the Settings window in front", settings?.isVisible == true && settings?.title == "Lyrify Settings")
            controller.bar.openSettings()
            check("opening Settings again opens no second window", controller.bar.settingsWindow === settings)
            settings?.close()
            let fresh = makeController()
            check("the first launch needs the welcome, and a controller alone does not show it", fresh.needsWelcome && fresh.welcomeWindow == nil)
            fresh.openWelcome()
            let welcome = fresh.welcomeWindow
            check("Welcome to Lyrify opens the Welcome window in front", welcome?.isVisible == true && welcome?.title == "Welcome to Lyrify")
            fresh.openWelcome()
            check("opening the welcome again opens no second window", fresh.welcomeWindow === welcome)
            welcome?.close()
            check("the welcome is not needed again after it was shown", !makeController().needsWelcome)
            var changed = BarStyle()
            changed.appearance = .dark
            changed.font = .serif
            changed.size = .large
            changed.glass = 0.9
            controller.bar.style = changed
            check("settings stay the same after a restart", makeController().bar.style == changed)
            check("Dark makes the Lyrics Bar dark", panel.appearance?.name == .darkAqua)
            controller.bar.style.appearance = .light
            check("Light makes the Lyrics Bar light", panel.appearance?.name == .aqua)
            controller.bar.style = BarStyle()
            check("Automatic follows the system", panel.appearance == nil)
            controller.bar.toggleBar()
            check("hidden stays hidden after a restart", !makeController().bar.barVisible)
            controller.bar.toggleBar()
            check("shown stays shown after a restart", makeController().bar.barVisible)

            @MainActor func step(_ reading: SpotifyReading, wait: Duration = .milliseconds(150)) async {
                spotify.reading = reading
                await controller.refresh()
                try? await Task.sleep(for: wait)
            }
            await step(.notRunning)
            check("no Spotify shows the no Spotify message", controller.session.content == .noSpotify)
            await step(.noPermission)
            check("no permission shows the permission message", controller.session.content == .noPermission)
            await step(.stopped)
            check("Spotify open with nothing playing says to play a song", controller.session.content == .nothingPlaying)
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: true), wait: .milliseconds(800))
            check("a playing song shows its Line in the strip of all Lines", controller.session.content == .line(Fakes.middle, paused: false))
            let barHeight = panel.frame.height
            check("the Lyrics Bar fits its words, narrower than the old 560 pt bar", panel.frame.width < 400 && panel.frame.width > 100)
            await controller.bar.play(from: 2)
            check("clicking a Line seeks Spotify to the Line's time", spotify.seeks == [20])
            check("the strip moves to the clicked Line at once", controller.session.content == .line(Fakes.last, paused: false))
            await controller.bar.play(from: 99)
            check("clicking a Line that is not there does nothing", spotify.seeks == [20])
            controller.bar.clickThrough = true
            await controller.bar.play(from: 0)
            controller.bar.clickThrough = false
            check("clicking a Line does nothing while Click-Through is on", spotify.seeks == [20])
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: false))
            check("pausing keeps the Line, dimmed", controller.session.content == .line(Fakes.middle, paused: true))
            check("a paused strip dims to 0.75, a playing one and a message do not",
                  BarView.opacity(controller.session.content) == 0.75 && BarView.opacity(.line(Fakes.middle, paused: false)) == 1 && BarView.opacity(.noSpotify) == 1)
            let pausedID = BarView.blockID(controller.session.content, track: controller.session.track)
            check("a new Line in the same Song keeps the strip's identity", BarView.blockID(.line(Fakes.last, paused: false), track: controller.session.track) == pausedID)
            check("a new Song gives the strip a new identity", BarView.blockID(.line(Fakes.middle, paused: false), track: Fakes.withArt) != pausedID)
            check("Reduce Motion shortens the fade", BarView.fadeDuration(reduceMotion: true) < BarView.fadeDuration(reduceMotion: false))
            controller.session.nudgeTiming(by: Timings.step)
            controller.session.nudgeTiming(by: Timings.step)
            check("Show Lyrics Earlier adds half a second a step", controller.session.timing == 1)
            await step(.playback(Fakes.withLyrics, position: 9.2, isPlaying: true))
            check("Timing moves the Line earlier", controller.session.content == .line(Fakes.middle, paused: false))
            check("Timing survives a restart", makeController().session.timings.offsets == [Timings.key(for: Fakes.withLyrics): 1])
            await controller.bar.play(from: 2)
            check("clicking a Line seeks with the Timing taken off", spotify.seeks == [20, 19])
            controller.session.nudgeTiming(by: -Timings.step)
            check("Show Lyrics Later takes half a second off", controller.session.timing == 0.5)
            controller.session.resetTiming()
            check("Reset Timing sets it to zero and forgets the Song", controller.session.timing == 0 && makeController().session.timings.offsets.isEmpty)
            controller.session.nudgeTiming(by: -Timings.step)
            check("Show Lyrics Later can go below zero", controller.session.timing == -0.5)
            controller.session.resetTiming()
            await step(.playback(Fakes.withoutLyrics, position: 5, isPlaying: true))
            check("Timing cannot change without synced lyrics", !controller.session.canAdjustTiming)
            await step(.playback(Fakes.withLyrics, position: 5, isPlaying: true))
            check("Timing can change again with synced lyrics", controller.session.canAdjustTiming)
            check("the first Line is at the top of the strip", controller.session.content == .line(Fakes.first, paused: false))
            check("the bar keeps its height on the first Line", panel.frame.height == barHeight)
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: true))
            check("the next Line has the next index", { if case let .line(window, _) = controller.session.content { window.index == 1 } else { false } }())
            await step(.playback(Fakes.withLyrics, position: 25, isPlaying: true))
            check("the last Line is at the end of the strip", controller.session.content == .line(Fakes.last, paused: false))
            check("the bar keeps its height on the last Line", panel.frame.height == barHeight)
            await step(.playback(Fakes.slow, position: 5, isPlaying: true), wait: .milliseconds(20))
            check("a new song never shows the old song's Line", controller.session.content == .song(Fakes.slow, note: nil))
            try? await Task.sleep(for: .milliseconds(400))
            check("a slow fetch shows Looking for lyrics…", controller.session.content == .song(Fakes.slow, note: .looking))
            await step(.playback(Fakes.withoutLyrics, position: 5, isPlaying: true))
            check("a song without lyrics says so", controller.session.content == .song(Fakes.withoutLyrics, note: .noLyrics))
            await step(.playback(Fakes.late, position: 5, isPlaying: false))
            check("paused before the first Line says Paused", controller.session.content == .song(Fakes.late, note: .paused))
            await step(.playback(Fakes.late, position: 5, isPlaying: true))
            check("playing before the first Line shows the title only", controller.session.content == .song(Fakes.late, note: nil))
            await step(.playback(Fakes.offline, position: 5, isPlaying: true))
            check("no connection says so", controller.session.content == .song(Fakes.offline, note: .offline))
            await step(.playback(Fakes.ad, position: 5, isPlaying: true))
            check("an ad shows the ad note and fetches no lyrics",
                  controller.session.content == .song(Fakes.ad, note: .ad) && controller.session.loader.lyrics == .none)
            await step(.playback(Fakes.instrumental, position: 5, isPlaying: true))
            check("an instrumental song says so", controller.session.content == .song(Fakes.instrumental, note: .instrumental))
            check("every state gives a visible text", [BarContent.noSpotify, .noPermission, .nothingPlaying, .song(Fakes.ad, note: .ad),
                  .song(Fakes.slow, note: .looking), .song(Fakes.withoutLyrics, note: .noLyrics), .song(Fakes.instrumental, note: .instrumental),
                  .song(Fakes.offline, note: .offline), .song(Fakes.late, note: .paused)].allSatisfy { !$0.text.isEmpty })
            await step(.playback(Fakes.plain, position: 5, isPlaying: true))
            check("a song with only plain lyrics shows them without a Line", controller.session.content == .plain(Fakes.plain, lines: Fakes.plainLines))
            await controller.bar.play(from: 0)
            check("clicking plain lyrics does not seek", spotify.seeks == [20, 19])
            await step(.playback(Fakes.plain, position: 50, isPlaying: true))
            check("plain lyrics do not move with the song", controller.session.content == .plain(Fakes.plain, lines: Fakes.plainLines))
            await step(.notRunning)
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: true))
            check("the bar recovers when Spotify comes back", controller.session.content == .line(Fakes.middle, paused: false))

            check("Hide When Spotify Is Closed is off at launch", !makeController().bar.hideWhenSpotifyClosed)
            await step(.notRunning, wait: .milliseconds(500))
            check("the bar stays when Spotify is closed and the setting is off", panel.isVisible)
            controller.bar.hideWhenSpotifyClosed = true
            check("Hide When Spotify Is Closed stays after a restart", makeController().bar.hideWhenSpotifyClosed)
            try? await Task.sleep(for: .milliseconds(500))
            check("the bar hides when Spotify is closed and the setting is on", !panel.isVisible)
            check("hiding for Spotify does not change the Show or Hide choice", controller.bar.barVisible && makeController().bar.barVisible)
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: true), wait: .milliseconds(500))
            check("the bar comes back when Spotify opens", panel.isVisible && panel.alphaValue == 1)
            controller.bar.toggleBar()
            await step(.notRunning, wait: .milliseconds(500))
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: true), wait: .milliseconds(500))
            check("a bar the user hid stays hidden when Spotify opens", !panel.isVisible)
            await step(.notRunning, wait: .milliseconds(500))
            controller.bar.toggleBar()
            check("showing the bar while Spotify is closed keeps it hidden", !panel.isVisible && controller.bar.barVisible)
            controller.bar.hideWhenSpotifyClosed = false
            try? await Task.sleep(for: .milliseconds(500))
            check("turning the setting off brings the bar back", panel.isVisible)
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: true))

            check("every Menu Bar Icon symbol exists in SF Symbols",
                  MenuBarStatus.allCases.allSatisfy { NSImage(systemSymbolName: $0.symbol, accessibilityDescription: nil) != nil })
            check("the Menu Bar Icon follows the session", controller.session.menuBarStatus == .playing)
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: false))
            check("the Menu Bar Icon shows paused", controller.session.menuBarStatus == .paused)
            await step(.notRunning)
            check("the Menu Bar Icon shows no lyrics without Spotify", controller.session.menuBarStatus == .idle)
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: true))

            await step(.playback(Fakes.withArt, position: 12, isPlaying: true))
            check("the cover of the playing song is loaded", controller.session.artwork != nil)
            check("a loaded cover gives a Cover Tint", controller.session.coverTint != nil)
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: true))
            check("a song without a cover address has no cover", controller.session.artwork == nil)
            await step(.playback(Fakes.withArt, position: 12, isPlaying: true))
            check("the same cover address is fetched only once", controller.session.artwork != nil && art.calls == ["https://fake.test/art"])
            await step(.playback(Fakes.withBrokenArt, position: 12, isPlaying: true))
            check("a cover that does not load leaves the placeholder and no Cover Tint", controller.session.artwork == nil && controller.session.coverTint == nil && controller.session.content == .line(Fakes.middle, paused: false))
            check("found lyrics are kept in the cache", cache.count == 6)
            controller.session.clearLyricsCache()
            check("Clear Lyrics Cache empties the cache", cache.count == 0 && controller.session.lyricsCacheCleared)

            check("polling is fast while a song plays and the bar is shown", controller.pollInterval == .milliseconds(250))
            controller.bar.toggleBar()
            check("polling is slow while the bar is hidden", controller.pollInterval == .seconds(1))
            controller.bar.toggleBar()
            await step(.playback(Fakes.withLyrics, position: 12, isPlaying: false))
            check("polling is slow while paused", controller.pollInterval == .seconds(1))
            await step(.notRunning)
            check("polling is slow without Spotify", controller.pollInterval == .seconds(1))

            let wasRunning = Spotify.isRunning
            var ticks = 0
            let ticker = Task { @MainActor in
                while !Task.isCancelled {
                    ticks += 1
                    try? await Task.sleep(for: .milliseconds(5))
                }
            }
            let began = ContinuousClock.now
            print("INFO Spotify reading: \(await Spotify.read())")
            let elapsed = began.duration(to: .now) / .milliseconds(1)
            ticker.cancel()
            check("reading Spotify does not block the main thread", ticks >= Int(elapsed / 5) / 2, "\(ticks) ticks in \(elapsed) ms")
            check("reading Spotify never launches it", wasRunning || !Spotify.isRunning)

            let known = Track(title: "Bohemian Rhapsody", artist: "Queen", album: "A Night at the Opera", duration: 355)
            let lines = await LRCLIB.fetch(known)?.lines
            check("LRCLIB returns synced lyrics for a known song", (lines?.count ?? 0) > 10, "\(lines?.count ?? -1) lines")
            let remaster = Track(title: "Under Pressure - Remastered 2011", artist: "Queen, David Bowie", album: "nothing like it", duration: 248)
            check("LRCLIB finds a remastered song by its plain title", (await LRCLIB.fetch(remaster)?.lines.count ?? 0) > 10)
            let unknown = Track(title: "zzqx no such song", artist: "zzqx", album: "zzqx", duration: 100)
            check("LRCLIB gives no lyrics, not an error, for an unknown song", await LRCLIB.fetch(unknown) == Lyrics.none)

            print(failures == 0 ? "SELFTEST PASS \(count) checks" : "SELFTEST FAIL \(failures) of \(count) checks")
            finish(code: failures == 0 ? 0 : 1)
        }
    }

    private static func check(_ name: String, _ ok: Bool, _ detail: String = "") {
        count += 1
        if !ok { failures += 1 }
        print(ok ? "PASS \(name)" : "FAIL \(name)\(detail.isEmpty ? "" : ": \(detail)")")
    }

    static func finish(code: Int32) {
        exitCode = code
        NSApp.terminate(nil)
    }
}

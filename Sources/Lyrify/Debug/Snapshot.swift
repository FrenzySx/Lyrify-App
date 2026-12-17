import AppKit
import IOKit.pwr_mgt
import LyrifyKit
import SwiftUI

/// Screenshot mode for agents:
///   APP_SNAPSHOT=/tmp/shots ~/Applications/Lyrify.app/Contents/MacOS/Lyrify
/// writes <page>-light.png and <page>-dark.png for the Lyrics Bar in every state, with fixed fake
/// content (no Spotify, no network), then quits. APP_SNAPSHOT_PAGES=bar-playing,bar-paused limits the pages.
enum Snapshot {
    static var requested: Bool { !(ProcessInfo.processInfo.environment["APP_SNAPSHOT"] ?? "").isEmpty }

    private struct Page {
        var name: String
        var reading: SpotifyReading
        var hovering = false
        var dragging = false
        var settings = false
        var welcome = false
        var reduceTransparency = false
        var style = BarStyle()
    }

    private static func styled(_ change: (inout BarStyle) -> Void) -> BarStyle {
        var style = BarStyle()
        change(&style)
        return style
    }

    private static let pages: [Page] = [
        Page(name: "bar-playing", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: true)),
        Page(name: "bar-first-line", reading: .playback(Fakes.withLyrics, position: 5, isPlaying: true)),
        Page(name: "bar-last-line", reading: .playback(Fakes.withLyrics, position: 25, isPlaying: true)),
        Page(name: "bar-long-line", reading: .playback(Fakes.withLongLine, position: 12, isPlaying: true)),
        Page(name: "bar-paused", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: false)),
        Page(name: "bar-no-lyrics", reading: .playback(Fakes.withoutLyrics, position: 5, isPlaying: true)),
        Page(name: "bar-instrumental", reading: .playback(Fakes.instrumental, position: 5, isPlaying: true)),
        Page(name: "bar-plain", reading: .playback(Fakes.plain, position: 5, isPlaying: true)),
        Page(name: "bar-paused-start", reading: .playback(Fakes.late, position: 5, isPlaying: false)),
        Page(name: "bar-offline", reading: .playback(Fakes.offline, position: 5, isPlaying: true)),
        Page(name: "bar-ad", reading: .playback(Fakes.ad, position: 5, isPlaying: true)),
        Page(name: "bar-loading", reading: .playback(Fakes.slow, position: 5, isPlaying: true)),
        Page(name: "bar-no-spotify", reading: .notRunning),
        Page(name: "bar-no-permission", reading: .noPermission),
        Page(name: "bar-stopped", reading: .stopped),
        Page(name: "bar-dragging", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: true), dragging: true),
        Page(name: "bar-appearance-light", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: true),
             style: styled { $0.appearance = .light }),
        Page(name: "bar-appearance-dark", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: true),
             style: styled { $0.appearance = .dark }),
        Page(name: "bar-font-rounded", reading: .playback(Fakes.withLongLine, position: 12, isPlaying: true),
             style: styled { $0.font = .rounded }),
        Page(name: "bar-font-serif", reading: .playback(Fakes.withLongLine, position: 12, isPlaying: true),
             style: styled { $0.font = .serif }),
        Page(name: "bar-font-monospaced", reading: .playback(Fakes.withLongLine, position: 12, isPlaying: true),
             style: styled { $0.font = .monospaced }),
        Page(name: "bar-size-small", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: true),
             style: styled { $0.size = .small }),
        Page(name: "bar-size-large", reading: .playback(Fakes.withLongLine, position: 12, isPlaying: true),
             style: styled { $0.size = .large }),
        Page(name: "bar-glass-clear", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: true),
             style: styled { $0.glass = 0 }),
        Page(name: "bar-glass-frosted", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: true),
             style: styled { $0.glass = 1 }),
        Page(name: "bar-accent", reading: .playback(Fakes.withArt, position: 12, isPlaying: true)),
        Page(name: "bar-reduce-transparency", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: true), reduceTransparency: true),
        Page(name: "welcome", reading: .stopped, welcome: true),
        Page(name: "welcome-no-permission", reading: .noPermission, welcome: true),
        Page(name: "settings", reading: .notRunning, settings: true),
        Page(name: "bar-hover", reading: .playback(Fakes.withLyrics, position: 12, isPlaying: true), hovering: true),
    ]

    static func run() {
        let env = ProcessInfo.processInfo.environment
        guard let dir = env["APP_SNAPSHOT"], !dir.isEmpty else { return }
        let only = env["APP_SNAPSHOT_PAGES"].map { Set($0.split(separator: ",").map(String.init)) }
        let spotify = FakeSpotify()
        let controller = AppController(read: spotify.read, loader: LyricsLoader(cache: LyricsCache(url: FileManager.default.temporaryDirectory.appending(path: "lyrify-snapshot-\(UUID().uuidString).json")), fetch: Fakes.fetch),
                                       artworks: ArtworkCache(fetch: FakeArtwork().fetch),
                                       defaults: freshDefaults("snapshot"))
        controller.bar.showBar()
        Task {
            // A sleeping display gives screencapture nothing.
            var activity: IOPMAssertionID = 0
            IOPMAssertionDeclareUserActivity("Snapshots" as CFString, kIOPMUserActiveLocal, &activity)
            var awake: IOPMAssertionID = 0
            IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
                                        IOPMAssertionLevel(kIOPMAssertionLevelOn), "Snapshots" as CFString, &awake)
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try? await Task.sleep(for: .seconds(1.5))
            var reduced = false
            for mode in ["light", "dark"] {
                NSApp.appearance = NSAppearance(named: mode == "light" ? .aqua : .darkAqua)
                for page in pages where only?.contains(page.name) ?? true {
                    spotify.reading = page.reading
                    controller.bar.hovering = page.hovering
                    controller.bar.dragging = page.dragging
                    controller.bar.style = page.style
                    if page.reduceTransparency || reduced {
                        reduced = page.reduceTransparency
                        let host = NSHostingView(rootView: BarView(session: controller.session, bar: controller.bar, opaque: reduced)
                            .frame(maxWidth: .infinity, maxHeight: .infinity))
                        host.sizingOptions = []
                        controller.bar.panel.contentView = host
                    }
                    await controller.session.refresh()
                    try? await Task.sleep(for: .seconds(0.8))
                    if page.settings {
                        controller.bar.openSettings()
                        try? await Task.sleep(for: .seconds(0.5))
                    }
                    if page.welcome {
                        controller.openWelcome()
                        try? await Task.sleep(for: .seconds(0.5))
                    }
                    capture(to: "\(dir)/\(page.name)-\(mode).png",
                            window: page.settings ? controller.bar.settingsWindow! : page.welcome ? controller.welcomeWindow! : controller.bar.panel)
                    if page.welcome { controller.welcomeWindow?.close() }
                    if page.settings { controller.bar.settingsWindow?.close() }
                }
            }
            print("SNAPSHOT done \(dir)")
            NSApp.terminate(nil)
        }
    }

    /// Captures the real window with screencapture, which needs Screen Recording permission for the
    /// app that started this one. Without it, falls back to drawing the view, which leaves materials blank.
    private static func capture(to path: String, window: NSWindow) {
        if NSApp.isHidden { NSApp.unhideWithoutActivation() }
        window.orderFrontRegardless()
        try? FileManager.default.removeItem(atPath: path)
        for _ in 1...3 {
            let shot = Process()
            shot.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
            shot.arguments = ["-x", "-o", "-l", String(window.windowNumber), path]
            try? shot.run()
            shot.waitUntilExit()
            if FileManager.default.fileExists(atPath: path) {
                print("SNAPSHOT \(path)")
                return
            }
            Thread.sleep(forTimeInterval: 0.5)
        }
        guard let view = window.contentView,
              let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
            print("SNAPSHOT \(path) (fallback: no Screen Recording permission, materials are blank)")
        }
    }
}

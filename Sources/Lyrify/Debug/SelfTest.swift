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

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

import AppKit
import LyrifyKit

final class LyricsPanel: NSPanel, NSWindowDelegate {
    static let initialSize = NSSize(width: 240, height: 80)

    private let store: BarStore
    var anchor: CGPoint
    private var lastSize: NSSize
    private var placing = false
    private var grab: NSPoint?
    private var shrink: Task<Void, Never>?

    init(store: BarStore) {
        self.store = store
        let start = BarPlacement.restored(center: store.center, size: Self.initialSize, screens: Self.screens)
        anchor = CGPoint(x: start.midX, y: start.midY)
        lastSize = start.size
        super.init(contentRect: start, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        delegate = self
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    /// Puts the bar back on a screen when the screens change under it.
    @objc func screensChanged() {
        let fixed = BarPlacement.restored(center: anchor, size: frame.size, screens: Self.screens)
        if fixed != frame { setFrame(fixed, display: true) }
    }

    private static var screens: [CGRect] { NSScreen.screens.map(\.visibleFrame) }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// Moves the bar so it stays under the pointer; `mouse` is in screen coordinates.

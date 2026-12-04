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
    func drag(to mouse: NSPoint) {
        let grab = grab ?? NSPoint(x: mouse.x - frame.origin.x, y: mouse.y - frame.origin.y)
        self.grab = grab
        setFrameOrigin(NSPoint(x: mouse.x - grab.x, y: mouse.y - grab.y))
    }

    func endDrag() { grab = nil }

    /// Grows at once so the animating bar is never cut off, and shrinks only once the animation is over.
    func fit(_ size: CGSize) {
        let size = NSSize(width: size.width.rounded(.up), height: size.height.rounded(.up))
        let grown = NSSize(width: max(frame.width, size.width), height: max(frame.height, size.height))
        if grown != frame.size { setContentSize(grown) }
        shrink?.cancel()
        shrink = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled, let self else { return }
            if frame.size != size { setContentSize(size) }
            invalidateShadow()
        }
    }

    /// The bar grows and shrinks with its words around a fixed centre.
    func windowDidResize(_ notification: Notification) {
        lastSize = frame.size
        placing = true
        setFrameOrigin(NSPoint(x: (anchor.x - frame.width / 2).rounded(), y: (anchor.y - frame.height / 2).rounded()))
        placing = false
    }

    func windowDidMove(_ notification: Notification) {
        guard !placing, frame.size == lastSize else { return }
        let fixed = BarPlacement.clamped(frame, screens: Self.screens)
        if fixed != frame { setFrame(fixed, display: true) }
        anchor = CGPoint(x: fixed.midX, y: fixed.midY)
        store.center = anchor
    }
}

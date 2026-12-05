import AppKit
import LyrifyKit
import Observation
import SwiftUI

@Observable
final class BarWindow {
    let panel: LyricsPanel
    private let store: BarStore
    private let session: LyricsSession
    private(set) var barVisible: Bool
    var hovering = false
    var dragging = false
    var locked: Bool {
        didSet { store.locked = locked }
    }
    var clickThrough: Bool {
        didSet {
            store.clickThrough = clickThrough
            applyClickThrough()
        }
    }
    var hideWhenSpotifyClosed: Bool {
        didSet {
            store.hideWhenSpotifyClosed = hideWhenSpotifyClosed
            syncSpotifyPresence()
        }
    }
    private var autoHidden = false
    var style: BarStyle {
        didSet {
            store.style = style
            applyAppearance()
        }
    }
    private(set) var settingsWindow: SettingsWindow?

    init(store: BarStore, session: LyricsSession) {
        self.store = store
        self.session = session
        panel = LyricsPanel(store: store)
        barVisible = store.isVisible
        style = store.style
        clickThrough = store.clickThrough
        locked = store.locked
        hideWhenSpotifyClosed = store.hideWhenSpotifyClosed
        applyAppearance()
        applyClickThrough()
    }

    private func applyClickThrough() {
        panel.ignoresMouseEvents = clickThrough
        if clickThrough { hovering = false }
    }

    private func applyAppearance() {
        panel.appearance = switch style.appearance {
        case .automatic: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }

    func showBar() {
        let host = NSHostingView(rootView: BarView(session: session, bar: self).frame(maxWidth: .infinity, maxHeight: .infinity))
        host.sizingOptions = []
        panel.contentView = host
        if barVisible, !autoHidden { panel.orderFrontRegardless() }
    }

    /// Fades the bar out while Spotify is closed and back in when it opens; the Show or Hide choice is untouched.
    func syncSpotifyPresence() {
        let hide = hideWhenSpotifyClosed && session.reading == .notRunning
        guard hide != autoHidden else { return }
        autoHidden = hide
        guard barVisible else { return }
        if hide {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                panel.animator().alphaValue = 0
            } completionHandler: {
                Task { @MainActor [self] in if autoHidden { panel.orderOut(nil) } }
            }
        } else {
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                panel.animator().alphaValue = 1
            }
        }
    }

    /// Moves the bar under the pointer, unless the position is locked.
    func drag(to mouse: NSPoint) {
        guard !locked else { return }
        dragging = true
        panel.drag(to: mouse)
    }

    func endDrag() {
        dragging = false
        panel.endDrag()
    }

    /// Shows the one Settings window in front, with nothing focused so a stray key does not record a shortcut.
    func openSettings() {
        let window = settingsWindow ?? SettingsWindow(session: session, bar: self)
        settingsWindow = window
        if !window.isVisible { session.lyricsCacheCleared = false }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        Task { window.makeFirstResponder(nil) }
    }

    func play(from line: Int) async {
        if !clickThrough { await session.play(from: line) }
    }

    func toggleBar() {
        barVisible.toggle()
        store.isVisible = barVisible
        panel.alphaValue = 1
        if barVisible, !autoHidden { panel.orderFrontRegardless() } else { panel.orderOut(nil) }
    }
}

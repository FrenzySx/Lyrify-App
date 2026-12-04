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


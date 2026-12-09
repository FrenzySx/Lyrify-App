import AppKit
import Foundation
import KeyboardShortcuts
import LyrifyKit

final class AppController {
    static let shared = AppController()

    let session: LyricsSession
    let bar: BarWindow
    private let store: BarStore
    private(set) var welcomeWindow: WelcomeWindow?

    var pollInterval: Duration {
        bar.barVisible && session.isPlaying ? .milliseconds(250) : .seconds(1)
    }

    init(read: @escaping @MainActor () async -> SpotifyReading = Spotify.read,
         seek: @escaping @MainActor (Double) async -> Void = Spotify.seek,
         loader: LyricsLoader = LyricsLoader(cache: LyricsCache()), artworks: ArtworkCache = ArtworkCache(),
         defaults: UserDefaults = .standard) {
        store = BarStore(defaults: defaults)
        session = LyricsSession(store: store, read: read, seek: seek, loader: loader, artworks: artworks)
        bar = BarWindow(store: store, session: session)
    }

    func refresh() async {
        await session.refresh()
        bar.syncSpotifyPresence()
    }

    var needsWelcome: Bool { !store.welcomeShown }

    func openWelcome() {
        let window = welcomeWindow ?? WelcomeWindow(session: session)
        welcomeWindow = window
        store.welcomeShown = true
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    func start() {
        bar.showBar()
        if needsWelcome { openWelcome() }
        KeyboardShortcuts.onKeyUp(for: .toggleLyrics) { [weak self] in self?.bar.toggleBar() }
        Task {
            while !Task.isCancelled {
                await refresh()
                try? await Task.sleep(for: pollInterval)
            }
        }
    }
}

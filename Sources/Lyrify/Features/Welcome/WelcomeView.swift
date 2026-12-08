import AppKit
import KeyboardShortcuts
import SwiftUI

struct WelcomeView: View {
    let session: LyricsSession
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 56, height: 56)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Welcome to Lyrify").font(.title2.bold())
                    Text("Live lyrics for the song playing in Spotify, in a small floating bar.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            VStack(alignment: .leading, spacing: 10) {
                row("lock.open", "Spotify access", permissionText)
                if session.reading == .noPermission {
                    Button("Open System Settings") { Spotify.openAutomationSettings() }
                        .padding(.leading, 30)
                }
                row("keyboard", "Show or Hide Lyrics", "Press \(KeyboardShortcuts.getShortcut(for: .toggleLyrics)?.description ?? "Not set") anywhere. You can change it in Settings.")
                row("arrow.up.and.down.and.arrow.left.and.right", "Move the bar", "Drag it anywhere. Lock Position in the menu bar menu keeps it where it is.")
                row("cursorarrow.click", "Click-Through", "Let clicks pass through the bar to the app below.")
                row("play", "Click a Line", "Play Spotify from that Line.")
                row("clock", "Timing", "Show Lyrics Earlier or Later fixes lyrics that run off.")
            }
            HStack {
                Spacer()
                Button("Get Started", action: close)
                    .keyboardShortcut(.defaultAction)
                    .controlSize(.large)
            }
        }
        .padding(24)
        .frame(width: 420)
        .fixedSize()
    }

    private var permissionText: String {
        session.reading == .noPermission
            ? "Lyrify cannot read Spotify yet. Allow it in System Settings, under Privacy & Security, Automation."
            : "macOS asks once if Lyrify may control Spotify. Choose OK so it can read the current song."
    }

    private func row(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol).frame(width: 20).foregroundStyle(.secondary).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.headline)
                Text(text).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

final class WelcomeWindow: CloseableWindow {
    convenience init(session: LyricsSession) {
        self.init(contentViewController: NSViewController())
        contentViewController = NSHostingController(rootView: WelcomeView(session: session) { [unowned self] in close() })
        title = "Welcome to Lyrify"
        styleMask = [.titled, .closable]
        isReleasedWhenClosed = false
        center()
    }
}

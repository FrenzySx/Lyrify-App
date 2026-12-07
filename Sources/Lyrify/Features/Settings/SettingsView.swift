import AppKit
import KeyboardShortcuts
import LyrifyKit
import ServiceManagement
import SwiftUI

extension KeyboardShortcuts.Name {
    static let toggleLyrics = Self("toggleLyrics", initial: .init(.l, modifiers: [.control, .option, .command]))
}

struct SettingsView: View {
    let session: LyricsSession
    @Bindable var bar: BarWindow
    @State private var login = SMAppService.mainApp.status

    var body: some View {
        Form {
            Section("General") {
                Toggle("Open at Login", isOn: Binding(get: { login == .enabled }, set: setOpenAtLogin))
                    .accessibilityHint("Starts Lyrify when you log in to your Mac")
                if login == .requiresApproval {
                    LabeledContent {
                        Button("Open Login Items") { SMAppService.openSystemSettingsLoginItems() }
                    } label: {
                        Text("Allow Lyrify in System Settings to open it at login.")
                            .foregroundStyle(.secondary)
                    }
                }
                KeyboardShortcuts.Recorder("Show or Hide Lyrics", name: .toggleLyrics)
                    .accessibilityHint("Press the keys you want to use anywhere to show or hide the Lyrics Bar")
                note(Toggle("Hide When Spotify Is Closed", isOn: $bar.hideWhenSpotifyClosed), "The Lyrics Bar comes back when Spotify opens.")
            }
            Section("Lyrics Bar") {
                choice("Appearance", $bar.style.appearance)
                choice("Font", $bar.style.font)
                choice("Text Size", $bar.style.size)
                    .pickerStyle(.segmented)
                note(Slider(value: $bar.style.glass, in: 0...1) {
                    Text("Glass")
                } minimumValueLabel: {
                    Text("Clear")
                } maximumValueLabel: {
                    Text("Frosted")
                }
                .accessibilityValue("\(Int((bar.style.glass * 100).rounded())) percent frosted"),
                     "How much of what is behind the Lyrics Bar shows through.")
            }
            Section("Lyrics") {
                note(LabeledContent("Lyrics Cache") {
                    Button(session.lyricsCacheCleared ? "Cleared" : "Clear Lyrics Cache") { session.clearLyricsCache() }
                        .disabled(session.lyricsCacheCleared)
                        .accessibilityHint("Deletes the saved lyrics from this Mac")
                }, "Lyrify keeps lyrics for up to 500 songs so they show at once, even offline.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .fixedSize()
    }

    private func note(_ control: some View, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            control
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// macOS may refuse or ask for approval; the switch always shows what macOS reports.
    private func setOpenAtLogin(_ on: Bool) {
        try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
        login = SMAppService.mainApp.status
    }

    private func choice<Value>(_ title: String, _ value: Binding<Value>) -> some View
    where Value: CaseIterable & Hashable & RawRepresentable<String>, Value.AllCases: RandomAccessCollection {
        Picker(title, selection: value) {
            ForEach(Value.allCases, id: \.self) { Text($0.rawValue.capitalized) }
        }
    }
}

final class SettingsWindow: CloseableWindow {
    convenience init(session: LyricsSession, bar: BarWindow) {
        self.init(contentViewController: NSHostingController(rootView: SettingsView(session: session, bar: bar)))
        title = "Lyrify Settings"
        styleMask = [.titled, .closable]
        isReleasedWhenClosed = false
        center()
    }
}

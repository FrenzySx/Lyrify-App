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

import AppKit
import LyrifyKit
import SwiftUI

struct BarView: View {
    let session: LyricsSession
    let bar: BarWindow
    var opaque = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency

    var body: some View {
        let reduceTransparency = systemReduceTransparency || opaque
        let content = session.content
        let blockID = Self.blockID(content, track: session.track)
        HStack(spacing: 12) {
            ZStack {
                block(content)
                    .id(blockID)
                    .transition(transition)
            }
            .opacity(Self.opacity(content))
            .animation(.smooth(duration: Self.fadeDuration(reduceMotion: reduceMotion)), value: blockID)
            .animation(.easeInOut(duration: Self.fadeDuration(reduceMotion: reduceMotion)), value: Self.opacity(content))
            .animation(.smooth(duration: 0.3), value: bar.style)
            .help(Self.helpText(content))
            .accessibilityElement(children: Self.blockID(content, track: session.track).hasPrefix("line") ? .contain : .ignore)
            .accessibilityLabel(session.current.map { "Lyrics. Song: \($0.title) by \($0.artist)" } ?? "Lyrics")
            .accessibilityValue(Self.spoken(content))
            if content == .noPermission {
                Button("Open System Settings") { Spotify.openAutomationSettings() }
                .controlSize(.small)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .frame(minWidth: 160)
        .glassEffect(reduceTransparency ? .identity : Self.glass(bar.style.glass), in: RoundedRectangle(cornerRadius: 16))
        .background {
            if reduceTransparency {
                RoundedRectangle(cornerRadius: 16).fill(Color(nsColor: .windowBackgroundColor))
                    .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.separator))
            }
        }
        .overlay {
            if bar.dragging {
                RoundedRectangle(cornerRadius: 16).strokeBorder(.tint, lineWidth: 3)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: bar.dragging)
        .overlay(alignment: .top) {
            if bar.hovering, let track = session.current, Self.showsSongInfo(content) {
                songInfo(track)
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .topTrailing) {

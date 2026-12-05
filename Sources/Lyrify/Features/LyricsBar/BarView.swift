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
            if bar.hovering {
                Button { bar.toggleBar() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .bold))
                        .frame(width: 16, height: 16)
                        .background(.primary.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
                .padding(4)
                .help("Hide the lyrics")
                .accessibilityLabel("Hide Lyrics")
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: bar.hovering)
        .fixedSize()
        .onGeometryChange(for: CGSize.self, of: \.size) { bar.panel.fit($0) }
        .onHover { bar.hovering = $0 }
        .gesture(
            DragGesture(minimumDistance: 3)
                .onChanged { _ in bar.drag(to: NSEvent.mouseLocation) }
                .onEnded { _ in bar.endDrag() }
        )
    }

    private static func color(_ tint: CoverTint?) -> Color? {
        guard let tint else { return nil }
        let dark = NSColor(srgbRed: tint.dark.red, green: tint.dark.green, blue: tint.dark.blue, alpha: 1)
        return Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : .labelColor
        })
    }

    private static func showsSongInfo(_ content: BarContent) -> Bool {
        switch content {
        case .line, .plain: true
        default: false
        }
    }

    private func songInfo(_ track: Track) -> some View {
        HStack(spacing: 5) {
            Group {
                if let artwork = session.artwork {
                    Image(nsImage: artwork).resizable().scaledToFill()
                } else {
                    Image(systemName: "music.note").font(.system(size: 9)).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(.primary.opacity(0.1))
                }
            }
            .frame(width: 16, height: 16)
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .accessibilityHidden(true)
            Text(track.label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(1)

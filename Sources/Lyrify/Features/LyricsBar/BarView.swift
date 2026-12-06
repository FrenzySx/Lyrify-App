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
                .truncationMode(.tail)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, 10)
        .padding(.trailing, 28)
        .padding(.top, 3)
        .help(track.label)
        .accessibilityHidden(true)
    }

    /// Clear glass below a quarter, regular glass from there; a tint of the window colour thickens both.
    private static func glass(_ amount: Double) -> Glass {
        let window = Color(nsColor: .windowBackgroundColor)
        if amount < 0.25 { return .clear.tint(window.opacity(amount / 0.25 * 0.15)) }
        let tint = (amount - 0.25) / 0.75 * 0.7
        return tint > 0 ? .regular.tint(window.opacity(tint)) : .regular
    }

    private var transition: AnyTransition {
        reduceMotion ? .opacity : .asymmetric(insertion: .opacity.combined(with: .offset(y: 8)),
                                              removal: .opacity.combined(with: .offset(y: -8)))
    }

    static func opacity(_ content: BarContent) -> Double {
        if case .line(_, paused: true) = content { 0.75 } else { 1 }
    }

    static func fadeDuration(reduceMotion: Bool) -> Double { reduceMotion ? 0.2 : 0.35 }

    /// A new id replaces the block with a crossfade; a new Line does not, the rows slide instead (LineStack).
    /// The id of a Line strip includes the Song, so a new Song fades instead of sliding.
    static func blockID(_ content: BarContent, track: Track?) -> String {
        switch content {
        case .line: "line-\(track.map(Timings.key(for:)) ?? "")"
        case .plain: "plain"
        case .song: "song"
        case .noSpotify: "no-spotify"
        case .noPermission: "no-permission"
        case .nothingPlaying: "nothing-playing"
        }
    }

    @ViewBuilder
    private func block(_ content: BarContent) -> some View {
        VStack(spacing: 3) {
            switch content {
            case let .line(window, _):
                LineStack(window: window, tint: Self.color(session.coverTint), style: bar.style, reduceMotion: reduceMotion,
                          play: bar.clickThrough ? nil : { line in Task { await bar.play(from: line) } })
            case let .plain(_, lines):
                status(content)
                let width = bar.style.width(lines)
                ScrollView {
                    VStack(spacing: bar.style.gap) {
                        ForEach(Array(lines.enumerated()), id: \.offset) { _, text in
                            Text(text)
                                .font(Font(bar.style.textFont as CTFont))
                                .multilineTextAlignment(.center)
                                .frame(width: width)
                        }
                    }
                }
                .frame(width: width, height: bar.style.stripHeight)
            case let .song(track, note):
                Text(track.label)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                    .frame(width: Self.width([(track.label, 13, .semibold)]))
                if note != nil { status(content) }
            case .noSpotify, .nothingPlaying:
                status(content)
            case .noPermission:
                Text(content.text)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: 380)
            }
        }
    }

    private func status(_ content: BarContent) -> some View {
        HStack(spacing: 5) {
            if let symbol = content.symbol { Image(systemName: symbol).accessibilityHidden(true) }
            Text(content.text)
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
    }

    /// The widest of the texts as one line, at most `BarStyle.maxWidth`; text wider than that wraps.
    private static func width(_ items: [(String?, CGFloat, NSFont.Weight)]) -> CGFloat {
        let widest = items.map { text, size, weight in
            ((text ?? "") as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: size, weight: weight)]).width
        }.max() ?? 0
        return min(widest.rounded(.up) + 2, BarStyle.maxWidth)
    }

    private static func helpText(_ content: BarContent) -> String {
        if case let .line(window, _) = content { return window.current }
        return ""
    }

    private static func spoken(_ content: BarContent) -> String {
        switch content {
        case let .line(window, paused): paused ? "Paused. \(window.current)" : window.current
        case let .plain(_, lines): "\(content.text), \(lines.first ?? "")"
        case let .song(track, note): [track.title, track.artist, note?.text].compactMap { $0 }.joined(separator: ", ")
        case .noPermission: "Lyrify needs permission to control Spotify"
        case .noSpotify, .nothingPlaying: content.text
        }
    }
}

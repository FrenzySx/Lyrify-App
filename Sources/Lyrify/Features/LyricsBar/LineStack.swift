import AppKit
import LyrifyKit
import SwiftUI

/// All of the song's Lines as one page behind a fixed focus. A new Line scrolls the whole page up at once and only
/// moves the focus by opacity, as Apple Music does; the text never changes size and the bar keeps its size.
struct LineStack: View {
    let window: LyricWindow
    let tint: Color?
    let style: BarStyle
    let reduceMotion: Bool
    let play: ((Int) -> Void)?

    private static let slide = Animation.timingCurve(0.4, 0.8, 0.6, 1.0, duration: 0.42)

    var body: some View {
        if reduceMotion {
            ZStack { strip.id(window.index).transition(.opacity) }
                .animation(.easeInOut(duration: 0.2), value: window.index)
        } else {
            strip
        }
    }

    @ViewBuilder
    private var strip: some View {
        let lines = window.lines
        let index = window.index
        let width = style.width(lines)
        let heights = lines.map { style.rowHeight($0, width: width) }
        let above = heights.prefix(index).reduce(0) { $0 + $1 + style.gap }
        let shift = style.stripHeight / 2 - above - (heights.indices.contains(index) ? heights[index] : 0) / 2
        VStack(spacing: style.gap) {
            ForEach(Array(lines.enumerated()), id: \.offset) { row, text in
                Text(text)
                    .font(Font(style.textFont as CTFont))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .foregroundStyle(row == index ? tint ?? .primary : .primary)
                    .frame(width: width, height: heights[row])
                    .contentShape(Rectangle())
                    .onTapGesture { play?(row) }
                    .pointerStyle(play == nil ? nil : .link)
                    .help(play == nil ? window.current : "Play from this Line")
                    .accessibilityAddTraits(play == nil ? [] : .isButton)
                    .accessibilityAction(named: "Play from this Line") { play?(row) }
                    .opacity(row == index ? 1 : 0.35)
                    .animation(.easeInOut(duration: 0.4), value: index)
            }
        }
        .offset(y: shift)
        .animation(reduceMotion ? nil : Self.slide, value: index)
        .frame(width: width, height: style.stripHeight, alignment: .top)
        .clipped()
        .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.1),
                                     .init(color: .black, location: 0.9), .init(color: .clear, location: 1)],
                             startPoint: .top, endPoint: .bottom))
    }
}

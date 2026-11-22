import AppKit

/// The Lyrics Bar's text measured in the chosen font, so the bar knows its size without laying the text out.
extension BarStyle {
    public static let maxWidth: CGFloat = 520

    public var pointSize: CGFloat {
        switch size {
        case .small: 14
        case .medium: 16
        case .large: 20
        }
    }

    /// Space between Lines, and the height of the strip's window: both grow with the text.
    public var gap: CGFloat { (pointSize * 6 / 16).rounded() }
    public var stripHeight: CGFloat { (pointSize * 84 / 16).rounded() }

    public var textFont: NSFont {
        let base = NSFont.systemFont(ofSize: pointSize, weight: .semibold)
        let design: NSFontDescriptor.SystemDesign = switch font {
        case .system: .default
        case .rounded: .rounded
        case .serif: .serif
        case .monospaced: .monospaced
        }
        return base.fontDescriptor.withDesign(design).flatMap { NSFont(descriptor: $0, size: pointSize) } ?? base
    }

    public var lineHeight: CGFloat {
        let font = textFont
        return (font.ascender - font.descender + font.leading).rounded(.up)
    }

    /// The widest Line as one line, at most `maxWidth`; wider Lines wrap.
    public func width(_ lines: [String]) -> CGFloat {
        let font = textFont
        let widest = lines.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        return min(widest.rounded(.up) + 2, Self.maxWidth)
    }

    /// One or two text lines.
    public func rowHeight(_ text: String, width: CGFloat) -> CGFloat {
        let bounds = (text as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude),
            options: .usesLineFragmentOrigin, attributes: [.font: textFont])
        return CGFloat(min(2, max(1, Int((bounds.height / lineHeight).rounded())))) * lineHeight
    }
}

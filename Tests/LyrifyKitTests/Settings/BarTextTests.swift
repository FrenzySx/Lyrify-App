import Testing
@testable import LyrifyKit

private func style(_ font: BarStyle.FontStyle) -> BarStyle {
    var style = BarStyle()
    style.font = font
    return style
}

@Test func barWidthIsMeasuredInTheChosenFont() {
    let line = "illicit million"
    #expect(style(.monospaced).width([line]) > style(.system).width([line]))
    #expect(style(.serif).width([String(repeating: "word ", count: 80)]) == BarStyle.maxWidth)
    #expect(style(.rounded).textFont.fontDescriptor.symbolicTraits.contains(.monoSpace) == false)
    for font in BarStyle.FontStyle.allCases {
        let s = style(font)
        #expect(s.rowHeight(line, width: 520) == s.lineHeight)
        let long = String(repeating: "word ", count: 30)
        let height = s.rowHeight(long, width: 300)
        let lines = Int(height / s.lineHeight)
        #expect(lines == 2)
    }
}

@Test func barGrowsWithTheTextSize() {
    var small = BarStyle(), medium = BarStyle(), large = BarStyle()
    small.size = .small
    large.size = .large
    let styles = [small, medium, large]
    let points = styles.map(\.pointSize)
    let lines = styles.map(\.lineHeight)
    let gaps = styles.map(\.gap)
    let strips = styles.map(\.stripHeight)
    #expect(points == [14, 16, 20])
    #expect(lines == lines.sorted() && Set(lines).count == 3)
    #expect(gaps == gaps.sorted())
    #expect(strips == strips.sorted() && Set(strips).count == 3)
    let mediumStrip = medium.stripHeight
    #expect(mediumStrip == 84)
}

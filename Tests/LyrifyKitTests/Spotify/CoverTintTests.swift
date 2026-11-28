import Testing
@testable import LyrifyKit

struct CoverTintTests {
    private let samples = [RGB(1, 0, 0), RGB(0, 1, 0), RGB(0, 0, 1), RGB(1, 1, 0), RGB(0, 0, 0), RGB(1, 1, 1), RGB(0.5, 0.5, 0.5), RGB(0.9, 0.2, 0.6)]

    @Test func keepsTheHueOfAColorfulCover() {
        let tint = CoverTint(average: RGB(0.2, 0.3, 0.9))
        #expect(abs(tint.dark.hsb.hue - RGB(0.2, 0.3, 0.9).hsb.hue) < 0.001)
    }

    @Test func tintReadsOnDarkGlass() {
        for sample in samples {
            let tint = CoverTint(average: sample)
            #expect(tint.dark.contrast(with: RGB(0.1, 0.1, 0.1)) >= 4.5)
        }
    }

    @Test func limitsSaturation() {
        for sample in samples {
            let tint = CoverTint(average: sample)
            #expect(tint.dark.hsb.saturation <= 0.6001)
        }
    }
}

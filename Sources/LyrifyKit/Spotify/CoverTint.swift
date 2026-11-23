import Foundation

public struct RGB: Equatable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(_ red: Double, _ green: Double, _ blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public var luminance: Double {
        func linear(_ value: Double) -> Double { value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    public func contrast(with other: RGB) -> Double {
        let (high, low) = (max(luminance, other.luminance), min(luminance, other.luminance))
        return (high + 0.05) / (low + 0.05)
    }

    var hsb: (hue: Double, saturation: Double, brightness: Double) {
        let high = max(red, green, blue), low = min(red, green, blue), delta = high - low
        var hue = 0.0
        if delta > 0 {
            if high == red { hue = ((green - blue) / delta).truncatingRemainder(dividingBy: 6) }
            else if high == green { hue = (blue - red) / delta + 2 }
            else { hue = (red - green) / delta + 4 }
            hue = (hue / 6 + 1).truncatingRemainder(dividingBy: 1)
        }
        return (hue, high == 0 ? 0 : delta / high, high)
    }

    init(hue: Double, saturation: Double, brightness: Double) {
        let sector = hue * 6, chroma = brightness * saturation
        let x = chroma * (1 - abs(sector.truncatingRemainder(dividingBy: 2) - 1)), m = brightness - chroma
        let (r, g, b): (Double, Double, Double) = switch Int(sector) % 6 {
        case 0: (chroma, x, 0)
        case 1: (x, chroma, 0)
        case 2: (0, chroma, x)
        case 3: (0, x, chroma)
        case 4: (x, 0, chroma)
        default: (chroma, 0, x)
        }
        self.init(r + m, g + m, b + m)
    }
}

/// One soft, bright color from a cover's average color for dark glass; light glass keeps the plain text color.
public struct CoverTint: Equatable, Sendable {
    public var dark: RGB

    public init(average: RGB) {
        let (hue, saturation, _) = average.hsb
        let soft = min(max(saturation, 0.3), 0.6)
        dark = RGB(hue: hue, saturation: soft * 0.8, brightness: 0.95)
    }
}

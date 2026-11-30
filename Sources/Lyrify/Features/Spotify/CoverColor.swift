import AppKit
import LyrifyKit

extension NSImage {
    /// Average color of the image drawn down to 8 by 8 pixels.
    var averageColor: RGB? {
        guard let cgImage = cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        let side = 8
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            context.interpolationQuality = .medium
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return nil }
        var sum = [0.0, 0.0, 0.0], weight = 0.0
        for index in stride(from: 0, to: pixels.count, by: 4) {
            let alpha = Double(pixels[index + 3]) / 255
            guard alpha > 0 else { continue }
            for channel in 0..<3 { sum[channel] += Double(pixels[index + channel]) / 255 / alpha }
            weight += 1
        }
        guard weight > 0 else { return nil }
        return RGB(sum[0] / weight, sum[1] / weight, sum[2] / weight)
    }
}

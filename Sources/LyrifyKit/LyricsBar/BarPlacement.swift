import CoreGraphics

public enum BarPlacement {
    public static let minVisible = CGSize(width: 80, height: 24)

    /// Bottom centre of the screen, a little above the Dock.
    public static func defaultFrame(size: CGSize, screen: CGRect) -> CGRect {
        CGRect(x: screen.midX - size.width / 2, y: screen.minY + 80, width: size.width, height: size.height)
    }

    /// The saved centre when the bar is still on a screen there, else the default spot on the first (main) screen.
    public static func restored(center: CGPoint?, size: CGSize, screens: [CGRect]) -> CGRect {
        if let center {
            let saved = CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2, width: size.width, height: size.height)
            if isOnScreen(saved, screens: screens) { return saved }
        }
        return defaultFrame(size: size, screen: screens.first ?? CGRect(origin: .zero, size: size))
    }

    public static func isOnScreen(_ frame: CGRect, screens: [CGRect]) -> Bool {
        screens.contains {
            let shown = frame.intersection($0)
            return !shown.isNull && shown.width >= minVisible.width && shown.height >= minVisible.height
        }
    }

    /// The frame as is when enough of it is on a screen, else pulled back onto the nearest screen.
    public static func clamped(_ frame: CGRect, screens: [CGRect]) -> CGRect {
        guard !isOnScreen(frame, screens: screens) else { return frame }
        let center = CGPoint(x: frame.midX, y: frame.midY)
        guard let screen = screens.min(by: { distance(from: center, to: $0) < distance(from: center, to: $1) }) else { return frame }
        var moved = frame
        moved.origin.x = min(max(frame.minX, screen.minX - frame.width + minVisible.width), screen.maxX - minVisible.width)
        moved.origin.y = min(max(frame.minY, screen.minY - frame.height + minVisible.height), screen.maxY - minVisible.height)
        return moved
    }

    private static func distance(from point: CGPoint, to rect: CGRect) -> Double {
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }
}

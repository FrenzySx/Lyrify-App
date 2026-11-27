import CoreGraphics
import Testing
@testable import LyrifyKit

private let main = CGRect(x: 0, y: 0, width: 1440, height: 900)
private let right = CGRect(x: 1440, y: 0, width: 1920, height: 1080)
private let size = CGSize(width: 560, height: 72)

@Test func defaultFrameIsBottomCentre() {
    let frame = BarPlacement.defaultFrame(size: size, screen: main)
    #expect(frame.midX == main.midX)
    #expect(frame.minY == 80)
    #expect(frame.size == size)
}

@Test func aFrameOnAScreenStaysWhereItIs() {
    let frame = CGRect(x: 300, y: 200, width: 560, height: 72)
    #expect(BarPlacement.clamped(frame, screens: [main]) == frame)
}

@Test func aFrameOnTheSecondScreenStaysWhereItIs() {
    let frame = CGRect(x: 2000, y: 500, width: 560, height: 72)
    #expect(BarPlacement.clamped(frame, screens: [main, right]) == frame)
}

@Test func aFrameOffEveryScreenComesBackToTheNearestOne() {
    let far = CGRect(x: 9000, y: 9000, width: 560, height: 72)
    let back = BarPlacement.clamped(far, screens: [main])
    #expect(BarPlacement.isOnScreen(back, screens: [main]))
    let left = CGRect(x: -5000, y: 100, width: 560, height: 72)
    #expect(BarPlacement.isOnScreen(BarPlacement.clamped(left, screens: [main]), screens: [main]))
}

@Test func aBarOnlyBarelyOnScreenIsPulledBack() {
    let edge = CGRect(x: 1430, y: 300, width: 560, height: 72)
    let back = BarPlacement.clamped(edge, screens: [main])
    #expect(back.intersection(main).width >= BarPlacement.minVisible.width)
}

@Test func aSavedSpotOnAScreenIsRestored() {
    let center = CGPoint(x: 600, y: 300)
    let frame = BarPlacement.restored(center: center, size: size, screens: [main])
    #expect(CGPoint(x: frame.midX, y: frame.midY) == center)
}

@Test func aSavedSpotOnAMissingScreenFallsBackToTheDefault() {
    let gone = CGPoint(x: 2000, y: 500)
    let frame = BarPlacement.restored(center: gone, size: size, screens: [main])
    #expect(frame == BarPlacement.defaultFrame(size: size, screen: main))
}

@Test func noSavedSpotGivesTheDefault() {
    #expect(BarPlacement.restored(center: nil, size: size, screens: [main]) == BarPlacement.defaultFrame(size: size, screen: main))
}

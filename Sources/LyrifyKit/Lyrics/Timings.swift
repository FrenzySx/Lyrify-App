import Foundation

/// Each Song's Timing in seconds: positive shows Lines earlier. A Song at 0 has no entry.
public struct Timings: Equatable, Sendable {
    public static let step = 0.5

    public private(set) var offsets: [String: Double]

    public init(_ offsets: [String: Double] = [:]) { self.offsets = offsets }

    public static func key(for track: Track) -> String {
        track.id.isEmpty ? "\(track.title)|\(track.artist)" : track.id
    }

    public func offset(for track: Track) -> Double { offsets[Self.key(for: track)] ?? 0 }

    public mutating func nudge(_ track: Track, by delta: Double) {
        let next = offset(for: track) + delta
        offsets[Self.key(for: track)] = next == 0 ? nil : next
    }

    public mutating func reset(_ track: Track) { offsets[Self.key(for: track)] = nil }

    public static func label(_ offset: Double) -> String { String(format: "%+.1f s", offset) }
}

import Foundation

/// How the Lyrics Bar looks; chosen in Settings and kept between launches.
public struct BarStyle: Codable, Equatable, Sendable {
    public enum Appearance: String, Codable, CaseIterable, Sendable { case automatic, light, dark }
    public enum FontStyle: String, Codable, CaseIterable, Sendable { case system, rounded, serif, monospaced }
    public enum TextSize: String, Codable, CaseIterable, Sendable { case small, medium, large }

    public var appearance = Appearance.automatic
    public var font = FontStyle.system
    public var size = TextSize.medium
    /// 0 is the clearest glass, 1 the most frosted.
    public var glass = 0.25

    public init() {}
}

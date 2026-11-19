public enum Lyrics: Codable, Equatable, Sendable {
    case synced([LyricLine])
    case plain([String])
    case instrumental
    case none

    public var lines: [LyricLine] {
        if case let .synced(lines) = self { lines } else { [] }
    }

    /// Where Spotify should jump to for a synced Line with the Song's Timing; nil for any other lyrics or a Line that is not there.
    public func seekTime(line index: Int, timing: Double = 0) -> Double? {
        lines.indices.contains(index) ? max(0, lines[index].time - timing) : nil
    }

    var rank: Int {
        switch self {
        case .synced: 3
        case .instrumental: 2
        case .plain: 1
        case .none: 0
        }
    }
}

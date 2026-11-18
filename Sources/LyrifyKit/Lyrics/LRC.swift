import Foundation

public struct LyricLine: Codable, Equatable, Sendable {
    public var time: Double
    public var text: String

    public init(time: Double, text: String) {
        self.time = time
        self.text = text
    }
}

/// The song's Lines as one strip and the one being sung.
public struct LyricWindow: Equatable, Sendable {
    public var lines: [String]
    public var index: Int
    public var current: String { lines[index] }

    public init(lines: [String], index: Int) {
        self.lines = lines
        self.index = index
    }
}

public enum LRC {
    /// Keeps only well-formed `[mm:ss.xx] text` lines; one line may carry several timestamps.
    public static func parse(_ text: String) -> [LyricLine] {
        var lines: [LyricLine] = []
        for raw in text.split(whereSeparator: \.isNewline) {
            var rest = Substring(raw)
            var times: [Double] = []
            while rest.hasPrefix("["), let close = rest.firstIndex(of: "]") {
                let tag = rest[rest.index(after: rest.startIndex)..<close]
                rest = rest[rest.index(after: close)...]
                if let time = seconds(tag) { times.append(time) }
            }
            let body = rest.trimmingCharacters(in: .whitespaces)
            guard !body.isEmpty else { continue }
            lines += times.map { LyricLine(time: $0, text: body) }
        }
        return lines.sorted { $0.time < $1.time }
    }

    private static func seconds(_ tag: Substring) -> Double? {
        let parts = tag.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, let minutes = Double(parts[0]), let secs = Double(parts[1]),
              minutes >= 0, secs >= 0 else { return nil }
        return minutes * 60 + secs
    }

    /// All Lines with the one being sung at `position`; nil before the first line.
    public static func window(in lines: [LyricLine], at position: Double) -> LyricWindow? {
        guard let index = lines.lastIndex(where: { $0.time <= position }) else { return nil }
        return LyricWindow(lines: lines.map(\.text), index: index)
    }
}

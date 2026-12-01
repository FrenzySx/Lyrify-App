import Foundation
import LyrifyKit

struct BarStore {
    let defaults: UserDefaults

    var center: CGPoint? {
        get {
            guard let point = defaults.array(forKey: "barCenter") as? [Double], point.count == 2 else { return nil }
            return CGPoint(x: point[0], y: point[1])
        }
        nonmutating set { defaults.set(newValue.map { [$0.x, $0.y] }, forKey: "barCenter") }
    }

    var style: BarStyle {
        get { defaults.data(forKey: "barStyle").flatMap { try? JSONDecoder().decode(BarStyle.self, from: $0) } ?? BarStyle() }
        nonmutating set { defaults.set(try? JSONEncoder().encode(newValue), forKey: "barStyle") }
    }

    var clickThrough: Bool {
        get { defaults.bool(forKey: "clickThrough") }
        nonmutating set { defaults.set(newValue, forKey: "clickThrough") }
    }

    var locked: Bool {
        get { defaults.bool(forKey: "positionLocked") }
        nonmutating set { defaults.set(newValue, forKey: "positionLocked") }
    }

    var hideWhenSpotifyClosed: Bool {
        get { defaults.bool(forKey: "hideWhenSpotifyClosed") }
        nonmutating set { defaults.set(newValue, forKey: "hideWhenSpotifyClosed") }
    }

    var welcomeShown: Bool {
        get { defaults.bool(forKey: "welcomeShown") }
        nonmutating set { defaults.set(newValue, forKey: "welcomeShown") }
    }

    var isVisible: Bool {
        get { defaults.object(forKey: "barVisible") as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: "barVisible") }
    }

    var timings: Timings {
        get { Timings(defaults.dictionary(forKey: "timings") as? [String: Double] ?? [:]) }
        nonmutating set { defaults.set(newValue.offsets, forKey: "timings") }
    }
}

import Foundation

/// Album covers kept in memory by address, the oldest dropped past `limit`; an address is fetched once, even while in flight.
@MainActor
public final class ArtworkCache {
    private let limit: Int
    private let fetch: @Sendable (String) async -> Data?
    private var kept: [String: Data] = [:]
    private var order: [String] = []
    private var loading: [String: Task<Data?, Never>] = [:]

    public init(limit: Int = 20, fetch: @escaping @Sendable (String) async -> Data? = ArtworkCache.download) {
        self.limit = limit
        self.fetch = fetch
    }

    public static let download: @Sendable (String) async -> Data? = { address in
        guard let url = URL(string: address), url.scheme == "https" || url.scheme == "http",
              let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return data
    }

    public func data(for address: String) async -> Data? {
        if let data = kept[address] { return data }
        if let task = loading[address] { return await task.value }
        let fetch = fetch
        let task = Task { await fetch(address) }
        loading[address] = task
        let data = await task.value
        loading[address] = nil
        if let data {
            kept[address] = data
            order.append(address)
            while order.count > limit { kept[order.removeFirst()] = nil }
        }
        return data
    }
}

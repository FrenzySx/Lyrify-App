import Foundation
import Testing
@testable import LyrifyKit

private actor Calls {
    var addresses: [String] = []
    func add(_ address: String) { addresses.append(address) }
}

@MainActor
@Test func theSameAddressIsFetchedOnce() async {
    let calls = Calls()
    let cache = ArtworkCache { address in
        await calls.add(address)
        return Data(address.utf8)
    }
    #expect(await cache.data(for: "a") == Data("a".utf8))
    #expect(await cache.data(for: "a") == Data("a".utf8))
    async let first = cache.data(for: "b")
    async let second = cache.data(for: "b")
    _ = await (first, second)
    #expect(await calls.addresses == ["a", "b"])
}

@MainActor
@Test func aFailedFetchIsTriedAgainAndKeepsNothing() async {
    let calls = Calls()
    let cache = ArtworkCache { address in
        await calls.add(address)
        return nil
    }
    #expect(await cache.data(for: "a") == nil)
    #expect(await cache.data(for: "a") == nil)
    #expect(await calls.addresses == ["a", "a"])
}

@MainActor
@Test func theOldestCoverIsDroppedPastTheLimit() async {
    let calls = Calls()
    let cache = ArtworkCache(limit: 2) { address in
        await calls.add(address)
        return Data(address.utf8)
    }
    for address in ["a", "b", "c", "b", "a"] { _ = await cache.data(for: address) }
    #expect(await calls.addresses == ["a", "b", "c", "a"])
}

@Test func downloadRefusesWhatIsNotWeb() async {
    #expect(await ArtworkCache.download("file:///etc/hosts") == nil)
    #expect(await ArtworkCache.download("not a url") == nil)
}

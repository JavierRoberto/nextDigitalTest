import Foundation
import Testing
@testable import NextDigitalTest

@Suite("InMemorySearchCache")
struct InMemorySearchCacheTests {
    @Test("Returns nil on cache miss")
    func returnsNilWhenKeyNotPresent() async {
        // Arrange
        let clock = TestClock()
        let sut = InMemorySearchCache(ttl: 180, now: { clock.now() })

        // Act
        let value = await sut.value(forKey: "queen")

        // Assert
        #expect(value == nil)
    }

    @Test("Returns cached value while within TTL")
    func returnsValueBeforeTTLExpires() async {
        // Arrange
        let clock = TestClock()
        let sut = InMemorySearchCache(ttl: 180, now: { clock.now() })
        let expected = [Track.fixture(id: 10)]

        // Act
        await sut.insert(expected, forKey: "queen")
        clock.advance(by: 179)
        let cached = await sut.value(forKey: "queen")

        // Assert
        #expect(cached == expected)
    }

    @Test("Normalizes keys by trimming whitespace and ignoring case")
    func normalizesKeysForLookup() async {
        // Arrange
        let clock = TestClock()
        let sut = InMemorySearchCache(ttl: 180, now: { clock.now() })
        let expected = [Track.fixture(id: 11)]

        // Act
        await sut.insert(expected, forKey: "  QuEeN  ")
        let cached = await sut.value(forKey: "queen")

        // Assert
        #expect(cached == expected)
    }

    @Test("Returns nil once TTL has elapsed")
    func expiresEntryAfterTTL() async {
        // Arrange
        let clock = TestClock()
        let sut = InMemorySearchCache(ttl: 180, now: { clock.now() })
        await sut.insert([Track.fixture(id: 12)], forKey: "queen")

        // Act
        clock.advance(by: 180)
        let cached = await sut.value(forKey: "queen")

        // Assert
        #expect(cached == nil)
    }

    @Test("Removes all cached entries when removeAll is called")
    func removesAllEntries() async {
        // Arrange
        let clock = TestClock()
        let sut = InMemorySearchCache(ttl: 180, now: { clock.now() })
        await sut.insert([Track.fixture(id: 1)], forKey: "queen")
        await sut.insert([Track.fixture(id: 2)], forKey: "beatles")

        // Act
        await sut.removeAll()

        // Assert
        #expect(await sut.value(forKey: "queen") == nil)
        #expect(await sut.value(forKey: "beatles") == nil)
    }
}

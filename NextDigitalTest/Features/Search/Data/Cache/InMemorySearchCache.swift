import Foundation

actor InMemorySearchCache: SearchCache {
    static let defaultTTL: TimeInterval = 180 // 3 minutes

    private struct Entry {
        let value: [Track]
        let expirationDate: Date
    }

    private let ttl: TimeInterval
    private let now: @Sendable () -> Date
    private var storage: [String: Entry] = [:]

    init(
        ttl: TimeInterval = InMemorySearchCache.defaultTTL,
        now: @escaping @Sendable () -> Date = Date.init
    ) {
        self.ttl = ttl
        self.now = now
    }

    func value(forKey key: String) -> [Track]? {
        let normalizedKey = Self.normalize(key)
        guard let entry = storage[normalizedKey] else {
            return nil
        }

        if now() < entry.expirationDate {
            return entry.value
        }

        storage.removeValue(forKey: normalizedKey)
        return nil
    }

    func insert(_ value: [Track], forKey key: String) {
        let normalizedKey = Self.normalize(key)
        let expirationDate = now().addingTimeInterval(ttl)
        storage[normalizedKey] = Entry(value: value, expirationDate: expirationDate)
    }

    func removeAll() {
        storage.removeAll()
    }

    private static func normalize(_ key: String) -> String {
        key.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

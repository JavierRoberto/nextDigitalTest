import Foundation

protocol SearchCache: Sendable {
    func value(forKey key: String) async -> [Track]?
    func insert(_ value: [Track], forKey key: String) async
    func removeAll() async
}

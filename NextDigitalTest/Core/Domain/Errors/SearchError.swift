import Foundation

enum SearchError: Error, Equatable, Sendable {
    case invalidURL
    case networkUnavailable
    case invalidResponse(statusCode: Int)
    case decodingFailed
    case unexpected
}

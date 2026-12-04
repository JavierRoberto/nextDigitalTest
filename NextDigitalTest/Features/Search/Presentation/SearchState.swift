import Foundation

enum SearchState: Equatable, Sendable {
    case idle
    case loading
    case loaded([Track])
    case empty(query: String)
    case error(message: String)
}

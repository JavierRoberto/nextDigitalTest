import Foundation

protocol TrackSearchRepository: Sendable {
    func searchTracks(query: String) async throws -> [Track]
}

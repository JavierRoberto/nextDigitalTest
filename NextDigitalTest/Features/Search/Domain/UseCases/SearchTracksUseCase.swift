import Foundation

protocol SearchTracksUseCase: Sendable {
    func execute(query: String) async throws -> [Track]
}

struct DefaultSearchTracksUseCase: SearchTracksUseCase {
    private let repository: any TrackSearchRepository

    init(repository: any TrackSearchRepository) {
        self.repository = repository
    }

    func execute(query: String) async throws -> [Track] {
        try Task.checkCancellation()

        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedQuery.isEmpty else {
            return []
        }

        return try await repository.searchTracks(query: normalizedQuery)
    }
}

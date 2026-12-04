import Foundation

struct DefaultTrackSearchRepository: TrackSearchRepository {
    private let httpClient: any HTTPClient
    private let cache: any SearchCache

    init(
        httpClient: any HTTPClient,
        cache: any SearchCache
    ) {
        self.httpClient = httpClient
        self.cache = cache
    }

    func searchTracks(query: String) async throws -> [Track] {
        try Task.checkCancellation()

        let normalizedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedQuery.isEmpty else {
            return []
        }

        if let cachedTracks = await cache.value(forKey: normalizedQuery) {
            return cachedTracks
        }

        let request = try ITunesSearchEndpoint.searchRequest(term: normalizedQuery)
        let (data, response) = try await httpClient.data(for: request)

        try Task.checkCancellation()

        guard (200..<300).contains(response.statusCode) else {
            throw SearchError.invalidResponse(statusCode: response.statusCode)
        }

        let tracks = try decodeTracks(from: data)

        try Task.checkCancellation()
        await cache.insert(tracks, forKey: normalizedQuery)

        return tracks
    }

    private func decodeTracks(from data: Data) throws -> [Track] {
        do {
            let responseDTO = try JSONDecoder().decode(ITunesSearchResponseDTO.self, from: data)
            return TrackDTOMapper.map(responseDTO.results)
        } catch {
            throw SearchError.decodingFailed
        }
    }
}

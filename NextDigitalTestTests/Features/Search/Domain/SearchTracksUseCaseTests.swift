import Foundation
import Testing
@testable import NextDigitalTest

@Suite("SearchTracksUseCase")
struct SearchTracksUseCaseTests {
    @Test("Returns tracks and trims whitespace from query before calling repository")
    func executeReturnsTracksWithTrimmedQuery() async throws {
        // Arrange
        let expectedTracks = [Track.fixture(id: 1, title: "Yesterday", artistName: "The Beatles")]
        let repository = MockTrackSearchRepository(result: .success(expectedTracks))
        let sut = DefaultSearchTracksUseCase(repository: repository)

        // Act
        let tracks = try await sut.execute(query: "  The Beatles  ")

        // Assert
        #expect(tracks == expectedTracks)
        #expect(await repository.receivedQueries == ["The Beatles"])
    }

    @Test("Returns empty array without calling repository when query is blank")
    func executeWithBlankQuerySkipsRepository() async throws {
        // Arrange
        let repository = MockTrackSearchRepository(result: .success([Track.fixture()]))
        let sut = DefaultSearchTracksUseCase(repository: repository)

        // Act
        let tracks = try await sut.execute(query: "   \n\t ")

        // Assert
        #expect(tracks.isEmpty)
        #expect(await repository.receivedQueries.isEmpty)
    }

    @Test("Propagates domain error when repository fails")
    func executePropagatesRepositoryError() async {
        // Arrange
        let repository = MockTrackSearchRepository(result: .failure(SearchError.networkUnavailable))
        let sut = DefaultSearchTracksUseCase(repository: repository)

        // Act & Assert
        await #expect(throws: SearchError.networkUnavailable) {
            _ = try await sut.execute(query: "Queen")
        }
    }

    @Test("Propagates CancellationError when invoked from a cancelled task")
    func executePropagatesCancellation() async {
        // Arrange
        let repository = MockTrackSearchRepository(result: .success([Track.fixture()]))
        let sut = DefaultSearchTracksUseCase(repository: repository)

        // Act
        let task = Task {
            try await sut.execute(query: "Queen")
        }
        task.cancel()

        // Assert
        await #expect(throws: CancellationError.self) {
            _ = try await task.value
        }
    }
}

private actor MockTrackSearchRepository: TrackSearchRepository {
    private let result: Result<[Track], Error>
    private(set) var receivedQueries: [String] = []

    init(result: Result<[Track], Error>) {
        self.result = result
    }

    func searchTracks(query: String) async throws -> [Track] {
        try Task.checkCancellation()
        receivedQueries.append(query)
        return try result.get()
    }
}

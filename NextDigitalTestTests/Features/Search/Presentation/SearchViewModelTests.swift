import Foundation
import Testing
@testable import NextDigitalTest

@Suite("SearchViewModel")
@MainActor
struct SearchViewModelTests {
    @Test("Starts in idle state")
    func initialStateIsIdle() {
        // Arrange
        let useCase = StubSearchTracksUseCase(responses: [:])
        let sut = SearchViewModel(searchTracksUseCase: useCase, debounceDuration: .zero)

        // Assert
        #expect(sut.state == .idle)
    }

    @Test("Transitions to loaded state when search returns tracks")
    func searchSuccessTransitionsToLoaded() async {
        // Arrange
        let expected = [Track.fixture(id: 1, title: "Fix You", artistName: "Coldplay")]
        let useCase = StubSearchTracksUseCase(responses: ["coldplay": .success(expected)])
        let sut = SearchViewModel(searchTracksUseCase: useCase, debounceDuration: .zero)

        // Act
        sut.onQueryChanged("coldplay")
        await sut.waitForCurrentSearch()

        // Assert
        #expect(sut.state == .loaded(expected))
    }

    @Test("Transitions to empty state when search returns no tracks")
    func searchEmptyTransitionsToEmpty() async {
        // Arrange
        let useCase = StubSearchTracksUseCase(responses: ["zzznomatch": .success([])])
        let sut = SearchViewModel(searchTracksUseCase: useCase, debounceDuration: .zero)

        // Act
        sut.onQueryChanged("zzznomatch")
        await sut.waitForCurrentSearch()

        // Assert
        #expect(sut.state == .empty(query: "zzznomatch"))
    }

    @Test("Transitions to error state on failure and recovers on retry")
    func searchErrorAndRetryRecovers() async {
        // Arrange
        let expected = [Track.fixture(id: 7, title: "Starlight", artistName: "Muse")]
        let useCase = SequencedSearchTracksUseCase(results: [
            .failure(SearchError.networkUnavailable),
            .success(expected)
        ])
        let sut = SearchViewModel(searchTracksUseCase: useCase, debounceDuration: .zero)

        // Act (failure)
        sut.onQueryChanged("muse")
        await sut.waitForCurrentSearch()

        // Assert (error state)
        #expect(sut.state == .error(message: SearchError.networkUnavailable.localizedUserMessage))

        // Act (retry)
        sut.retry()
        await sut.waitForCurrentSearch()

        // Assert (recovered)
        #expect(sut.state == .loaded(expected))
    }

    @Test("Clearing query cancels pending search and resets state to idle")
    func clearingQueryResetsToIdle() async {
        // Arrange
        let controller = ControlledSearchTracksUseCase()
        let sut = SearchViewModel(searchTracksUseCase: controller, debounceDuration: .zero)

        // Act
        sut.onQueryChanged("queen")
        await controller.waitUntilStarted(query: "queen")
        sut.onQueryChanged("   ")
        await controller.waitUntilCancelled(query: "queen")
        await sut.waitForCurrentSearch()

        // Assert
        #expect(sut.state == .idle)
        #expect(await controller.cancelledQueries.contains("queen"))
    }

    @Test("New search cancels previous in-flight search and prevents stale results from overwriting state")
    func newSearchCancelsPreviousAndPreventsStaleOverwrite() async {
        // Arrange
        let staleTracks = [Track.fixture(id: 1, title: "Stale Queen Track", artistName: "Queen")]
        let latestTracks = [Track.fixture(id: 2, title: "Fresh Beatles Track", artistName: "The Beatles")]
        let controller = ControlledSearchTracksUseCase()
        let sut = SearchViewModel(searchTracksUseCase: controller, debounceDuration: .zero)

        // Act: start slow first search and wait until it is suspended in-flight
        sut.onQueryChanged("queen")
        await controller.waitUntilStarted(query: "queen")

        // Start second search before the first finishes
        sut.onQueryChanged("beatles")
        await controller.waitUntilStarted(query: "beatles")
        await controller.waitUntilCancelled(query: "queen")

        // Resolve the second search; stale request was cancelled and cannot overwrite state
        await controller.resume(query: "beatles", with: .success(latestTracks))
        await controller.resume(query: "queen", with: .success(staleTracks))
        await sut.waitForCurrentSearch()

        // Assert
        #expect(await controller.cancelledQueries.contains("queen"))
        #expect(sut.state == .loaded(latestTracks))
    }
}

private actor StubSearchTracksUseCase: SearchTracksUseCase {
    private let responses: [String: Result<[Track], Error>]

    init(responses: [String: Result<[Track], Error>]) {
        self.responses = responses
    }

    func execute(query: String) async throws -> [Track] {
        try Task.checkCancellation()
        guard let result = responses[query] else {
            return []
        }
        return try result.get()
    }
}

private actor SequencedSearchTracksUseCase: SearchTracksUseCase {
    private var results: [Result<[Track], Error>]

    init(results: [Result<[Track], Error>]) {
        self.results = results
    }

    func execute(query: String) async throws -> [Track] {
        try Task.checkCancellation()
        guard !results.isEmpty else {
            return []
        }
        return try results.removeFirst().get()
    }
}

private actor ControlledSearchTracksUseCase: SearchTracksUseCase {
    private var startedQueries: Set<String> = []
    private var startWaiters: [String: [CheckedContinuation<Void, Never>]] = [:]
    private var cancelWaiters: [String: [CheckedContinuation<Void, Never>]] = [:]
    private var pendingContinuations: [String: CheckedContinuation<[Track], Error>] = [:]
    private(set) var cancelledQueries: Set<String> = []

    func execute(query: String) async throws -> [Track] {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                if cancelledQueries.contains(query) {
                    continuation.resume(throwing: CancellationError())
                    return
                }
                pendingContinuations[query] = continuation
                startedQueries.insert(query)
                if let waiters = startWaiters.removeValue(forKey: query) {
                    waiters.forEach { $0.resume() }
                }
            }
        } onCancel: {
            Task {
                await self.markCancelled(query: query)
            }
        }
    }

    func waitUntilStarted(query: String) async {
        if startedQueries.contains(query) {
            return
        }
        await withCheckedContinuation { continuation in
            startWaiters[query, default: []].append(continuation)
        }
    }

    func waitUntilCancelled(query: String) async {
        if cancelledQueries.contains(query) {
            return
        }
        await withCheckedContinuation { continuation in
            cancelWaiters[query, default: []].append(continuation)
        }
    }

    func resume(query: String, with result: Result<[Track], Error>) {
        guard let continuation = pendingContinuations.removeValue(forKey: query) else {
            return
        }
        continuation.resume(with: result)
    }

    private func markCancelled(query: String) {
        cancelledQueries.insert(query)
        if let waiters = cancelWaiters.removeValue(forKey: query) {
            waiters.forEach { $0.resume() }
        }
        if let continuation = pendingContinuations.removeValue(forKey: query) {
            continuation.resume(throwing: CancellationError())
        }
    }
}

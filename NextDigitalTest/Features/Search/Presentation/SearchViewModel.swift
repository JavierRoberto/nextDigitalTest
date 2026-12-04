import Foundation
import Observation

@Observable
@MainActor
final class SearchViewModel {
    var query: String = ""
    private(set) var state: SearchState = .idle

    private let searchTracksUseCase: any SearchTracksUseCase
    private let debounceDuration: Duration
    private var searchTask: Task<Void, Never>?
    private var latestRequestID: UInt64 = 0

    init(
        searchTracksUseCase: any SearchTracksUseCase,
        debounceDuration: Duration = .milliseconds(300)
    ) {
        self.searchTracksUseCase = searchTracksUseCase
        self.debounceDuration = debounceDuration
    }

    func onQueryChanged(_ newQuery: String) {
        query = newQuery
        scheduleSearch(for: newQuery, applyDebounce: true)
    }

    func submitSearch() {
        scheduleSearch(for: query, applyDebounce: false)
    }

    func retry() {
        scheduleSearch(for: query, applyDebounce: false)
    }

    func cancelPendingSearch() {
        searchTask?.cancel()
        searchTask = nil
        latestRequestID &+= 1
    }

    func waitForCurrentSearch() async {
        await searchTask?.value
    }

    private func scheduleSearch(for rawQuery: String, applyDebounce: Bool) {
        searchTask?.cancel()
        latestRequestID &+= 1
        let requestID = latestRequestID

        let trimmedQuery = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else {
            searchTask = nil
            state = .idle
            return
        }

        let debounce = applyDebounce ? debounceDuration : .zero

        searchTask = Task { [weak self] in
            guard let self else { return }

            if debounce > .zero {
                do {
                    try await Task.sleep(for: debounce)
                } catch {
                    return
                }
            }

            guard !Task.isCancelled, requestID == self.latestRequestID else {
                return
            }

            self.state = .loading

            do {
                let tracks = try await self.searchTracksUseCase.execute(query: trimmedQuery)

                guard !Task.isCancelled, requestID == self.latestRequestID else {
                    return
                }

                if tracks.isEmpty {
                    self.state = .empty(query: trimmedQuery)
                } else {
                    self.state = .loaded(tracks)
                }
            } catch {
                guard !self.isCancellationError(error), !Task.isCancelled, requestID == self.latestRequestID else {
                    return
                }

                self.state = .error(message: self.message(for: error))
            }
        }
    }

    private func isCancellationError(_ error: Error) -> Bool {
        if error is CancellationError {
            return true
        }
        if let urlError = error as? URLError, urlError.code == .cancelled {
            return true
        }
        return false
    }

    private func message(for error: Error) -> String {
        if let searchError = error as? SearchError {
            return searchError.localizedUserMessage
        }
        return SearchError.unexpected.localizedUserMessage
    }
}

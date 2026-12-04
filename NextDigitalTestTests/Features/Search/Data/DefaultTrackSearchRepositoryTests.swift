import Foundation
import Testing
@testable import NextDigitalTest

@Suite("DefaultTrackSearchRepository")
struct DefaultTrackSearchRepositoryTests {
    @Test("Fetches from network on cache miss and returns cached result on hit without second network call")
    func usesCacheWithinTTLWithoutCallingNetworkAgain() async throws {
        // Arrange
        let clock = TestClock()
        let cache = InMemorySearchCache(ttl: 180, now: { clock.now() })
        let client = MockHTTPClient(responses: [
            .success((Self.sampleJSON(trackId: 1, title: "Bohemian Rhapsody"), Self.httpResponse(statusCode: 200)))
        ])
        let sut = DefaultTrackSearchRepository(httpClient: client, cache: cache)

        // Act
        let firstResult = try await sut.searchTracks(query: "Queen")
        clock.advance(by: 60)
        let secondResult = try await sut.searchTracks(query: "  queen  ")

        // Assert
        #expect(firstResult.count == 1)
        #expect(firstResult.first?.title == "Bohemian Rhapsody")
        #expect(secondResult == firstResult)
        #expect(await client.requestCount == 1)
    }

    @Test("Refetches from network and updates cache after TTL expires")
    func refetchesFromNetworkWhenCacheExpires() async throws {
        // Arrange
        let clock = TestClock()
        let cache = InMemorySearchCache(ttl: 180, now: { clock.now() })
        let client = MockHTTPClient(responses: [
            .success((Self.sampleJSON(trackId: 1, title: "Initial Result"), Self.httpResponse(statusCode: 200))),
            .success((Self.sampleJSON(trackId: 2, title: "Fresh Result"), Self.httpResponse(statusCode: 200)))
        ])
        let sut = DefaultTrackSearchRepository(httpClient: client, cache: cache)

        // Act
        let initial = try await sut.searchTracks(query: "queen")
        clock.advance(by: 181)
        let refreshed = try await sut.searchTracks(query: "queen")
        let cachedAfterRefresh = try await sut.searchTracks(query: "queen")

        // Assert
        #expect(initial.first?.title == "Initial Result")
        #expect(refreshed.first?.title == "Fresh Result")
        #expect(cachedAfterRefresh == refreshed)
        #expect(await client.requestCount == 2)
    }

    @Test("Does not cache empty result when network request fails")
    func doesNotPoisonCacheOnNetworkError() async throws {
        // Arrange
        let clock = TestClock()
        let cache = InMemorySearchCache(ttl: 180, now: { clock.now() })
        let client = MockHTTPClient(responses: [
            .failure(SearchError.networkUnavailable),
            .success((Self.sampleJSON(trackId: 9, title: "Recovered Track"), Self.httpResponse(statusCode: 200)))
        ])
        let sut = DefaultTrackSearchRepository(httpClient: client, cache: cache)

        // Act & Assert (failure)
        await #expect(throws: SearchError.networkUnavailable) {
            _ = try await sut.searchTracks(query: "coldplay")
        }

        // Act & Assert (retry hits network and succeeds)
        let recovered = try await sut.searchTracks(query: "coldplay")
        #expect(recovered.first?.title == "Recovered Track")
        #expect(await client.requestCount == 2)
    }

    @Test("Throws invalidResponse when HTTP status is not 2xx")
    func throwsInvalidResponseForServerError() async {
        // Arrange
        let cache = InMemorySearchCache()
        let client = MockHTTPClient(responses: [
            .success((Data(), Self.httpResponse(statusCode: 503)))
        ])
        let sut = DefaultTrackSearchRepository(httpClient: client, cache: cache)

        // Act & Assert
        await #expect(throws: SearchError.invalidResponse(statusCode: 503)) {
            _ = try await sut.searchTracks(query: "muse")
        }
    }

    @Test("Throws decodingFailed when payload is malformed JSON")
    func throwsDecodingFailedForMalformedPayload() async {
        // Arrange
        let cache = InMemorySearchCache()
        let malformedData = Data("not-valid-json".utf8)
        let client = MockHTTPClient(responses: [
            .success((malformedData, Self.httpResponse(statusCode: 200)))
        ])
        let sut = DefaultTrackSearchRepository(httpClient: client, cache: cache)

        // Act & Assert
        await #expect(throws: SearchError.decodingFailed) {
            _ = try await sut.searchTracks(query: "muse")
        }
    }

    private static func httpResponse(statusCode: Int) -> HTTPURLResponse {
        HTTPURLResponse(
            url: URL(string: "https://itunes.apple.com/search")!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: nil
        )!
    }

    private static func sampleJSON(trackId: Int, title: String) -> Data {
        let json = """
        {
          "resultCount": 1,
          "results": [
            {
              "trackId": \(trackId),
              "trackName": "\(title)",
              "artistName": "Queen",
              "collectionName": "Greatest Hits",
              "primaryGenreName": "Rock",
              "releaseDate": "1975-10-31T12:00:00Z",
              "trackTimeMillis": 354000,
              "trackPrice": 1.29,
              "currency": "USD",
              "artworkUrl100": "https://example.com/100x100bb.jpg"
            }
          ]
        }
        """
        return Data(json.utf8)
    }
}

private actor MockHTTPClient: HTTPClient {
    private var responses: [Result<(Data, HTTPURLResponse), Error>]
    private(set) var requestCount = 0

    init(responses: [Result<(Data, HTTPURLResponse), Error>]) {
        self.responses = responses
    }

    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        try Task.checkCancellation()
        requestCount += 1
        guard !responses.isEmpty else {
            throw SearchError.unexpected
        }
        return try responses.removeFirst().get()
    }
}

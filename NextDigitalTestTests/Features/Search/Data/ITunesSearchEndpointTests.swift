import Foundation
import Testing
@testable import NextDigitalTest

@Suite("ITunesSearchEndpoint")
struct ITunesSearchEndpointTests {
    @Test("Builds HTTPS GET request with expected host, path, headers, and default query items")
    func buildsDefaultSearchRequest() throws {
        // Act
        let request = try ITunesSearchEndpoint.searchRequest(term: "Queen")
        let url = try #require(request.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let queryItems = Dictionary(
            uniqueKeysWithValues: (components.queryItems ?? []).map { ($0.name, $0.value) }
        )

        // Assert
        #expect(request.httpMethod == "GET")
        #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
        #expect(components.scheme == "https")
        #expect(components.host == "itunes.apple.com")
        #expect(components.path == "/search")
        #expect(queryItems["term"] == "Queen")
        #expect(queryItems["media"] == "music")
        #expect(queryItems["entity"] == "song")
        #expect(queryItems["limit"] == "25")
    }

    @Test("Encodes spaces, accents, and reserved query characters safely without injecting extra parameters")
    func encodesSpecialCharactersSafely() throws {
        // Arrange
        let term = "Rosalía & C. Tangana?limit=999"

        // Act
        let request = try ITunesSearchEndpoint.searchRequest(term: term)
        let url = try #require(request.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        let queryItems = components.queryItems ?? []

        // Assert
        #expect(queryItems.count == 4)
        #expect(queryItems.first(where: { $0.name == "term" })?.value == term)
        #expect(queryItems.first(where: { $0.name == "limit" })?.value == "25")
        #expect(url.absoluteString.contains("%20"))
    }

    @Test("Applies custom limit query item when specified")
    func appliesCustomLimit() throws {
        // Act
        let request = try ITunesSearchEndpoint.searchRequest(term: "Coldplay", limit: 10)
        let url = try #require(request.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))

        // Assert
        #expect(components.queryItems?.first(where: { $0.name == "limit" })?.value == "10")
    }
}

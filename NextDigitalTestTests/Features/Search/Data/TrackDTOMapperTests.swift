import Foundation
import Testing
@testable import NextDigitalTest

@Suite("TrackDTOMapper")
struct TrackDTOMapperTests {
    @Test("Maps complete DTO to Track including upscaled artwork URL and ISO date")
    func mapsValidDTO() throws {
        // Arrange
        let dto = ITunesTrackDTO(
            trackId: 42,
            trackName: "Yellow",
            artistName: "Coldplay",
            collectionName: "Parachutes",
            primaryGenreName: "Alternative",
            releaseDate: "2000-06-26T12:00:00Z",
            trackTimeMillis: 269_000,
            trackPrice: 1.29,
            currency: "EUR",
            artworkUrl100: "https://example.com/image/100x100bb.jpg"
        )

        // Act
        let track = try #require(TrackDTOMapper.map(dto))

        // Assert
        #expect(track.id == 42)
        #expect(track.title == "Yellow")
        #expect(track.artistName == "Coldplay")
        #expect(track.albumName == "Parachutes")
        #expect(track.genre == "Alternative")
        #expect(track.releaseDate != nil)
        #expect(track.durationMillis == 269_000)
        #expect(track.price == 1.29)
        #expect(track.currency == "EUR")
        #expect(track.artworkThumbnailURL?.absoluteString == "https://example.com/image/100x100bb.jpg")
        #expect(track.artworkLargeURL?.absoluteString == "https://example.com/image/600x600bb.jpg")
    }

    @Test("Skips invalid DTO entries missing required identifiers or titles")
    func skipsInvalidDTOs() {
        // Arrange
        let dtos = [
            ITunesTrackDTO(
                trackId: nil,
                trackName: "Missing ID",
                artistName: "Artist",
                collectionName: nil,
                primaryGenreName: nil,
                releaseDate: nil,
                trackTimeMillis: nil,
                trackPrice: nil,
                currency: nil,
                artworkUrl100: nil
            ),
            ITunesTrackDTO(
                trackId: 1,
                trackName: "",
                artistName: "Artist",
                collectionName: nil,
                primaryGenreName: nil,
                releaseDate: nil,
                trackTimeMillis: nil,
                trackPrice: nil,
                currency: nil,
                artworkUrl100: nil
            ),
            ITunesTrackDTO(
                trackId: 2,
                trackName: "Valid Track",
                artistName: "Valid Artist",
                collectionName: "   ",
                primaryGenreName: nil,
                releaseDate: "invalid-date",
                trackTimeMillis: -50,
                trackPrice: -1.0,
                currency: "USD",
                artworkUrl100: nil
            )
        ]

        // Act
        let tracks = TrackDTOMapper.map(dtos)

        // Assert
        #expect(tracks.count == 1)
        #expect(tracks.first?.id == 2)
        #expect(tracks.first?.albumName == nil)
        #expect(tracks.first?.releaseDate == nil)
        #expect(tracks.first?.durationMillis == nil)
        #expect(tracks.first?.price == nil)
    }

    @Test("Deduplicates tracks with identical trackId preserving first occurrence order")
    func deduplicatesRepeatedTrackIDs() {
        // Arrange
        let dtos = [
            ITunesTrackDTO(
                trackId: 100,
                trackName: "First Version",
                artistName: "Queen",
                collectionName: nil,
                primaryGenreName: nil,
                releaseDate: "2020-05-01T10:20:30.500Z",
                trackTimeMillis: 200_000,
                trackPrice: 1.29,
                currency: "EUR",
                artworkUrl100: nil
            ),
            ITunesTrackDTO(
                trackId: 100,
                trackName: "Duplicate Version",
                artistName: "Queen",
                collectionName: nil,
                primaryGenreName: nil,
                releaseDate: nil,
                trackTimeMillis: 200_000,
                trackPrice: 1.29,
                currency: "EUR",
                artworkUrl100: nil
            ),
            ITunesTrackDTO(
                trackId: 200,
                trackName: "Second Track",
                artistName: "Queen",
                collectionName: nil,
                primaryGenreName: nil,
                releaseDate: nil,
                trackTimeMillis: 180_000,
                trackPrice: 0.99,
                currency: "EUR",
                artworkUrl100: nil
            )
        ]

        // Act
        let tracks = TrackDTOMapper.map(dtos)

        // Assert
        #expect(tracks.count == 2)
        #expect(tracks.map(\.id) == [100, 200])
        #expect(tracks.first?.title == "First Version")
        #expect(tracks.first?.releaseDate != nil)
    }
}

import Foundation
@testable import NextDigitalTest

extension Track {
    static func fixture(
        id: Int = 1,
        title: String = "Bohemian Rhapsody",
        artistName: String = "Queen",
        albumName: String? = "A Night at the Opera",
        genre: String? = "Rock",
        releaseDate: Date? = Date(timeIntervalSince1970: 183_945_600),
        durationMillis: Int? = 354_000,
        price: Double? = 1.29,
        currency: String? = "EUR",
        artworkThumbnailURL: URL? = URL(string: "https://example.com/100x100bb.jpg"),
        artworkLargeURL: URL? = URL(string: "https://example.com/600x600bb.jpg")
    ) -> Track {
        Track(
            id: id,
            title: title,
            artistName: artistName,
            albumName: albumName,
            genre: genre,
            releaseDate: releaseDate,
            durationMillis: durationMillis,
            price: price,
            currency: currency,
            artworkThumbnailURL: artworkThumbnailURL,
            artworkLargeURL: artworkLargeURL
        )
    }
}

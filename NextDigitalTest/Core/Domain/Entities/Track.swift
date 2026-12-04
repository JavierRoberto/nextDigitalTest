import Foundation

struct Track: Identifiable, Hashable, Sendable {
    let id: Int
    let title: String
    let artistName: String
    let albumName: String?
    let genre: String?
    let releaseDate: Date?
    let durationMillis: Int?
    let price: Double?
    let currency: String?
    let artworkThumbnailURL: URL?
    let artworkLargeURL: URL?
}

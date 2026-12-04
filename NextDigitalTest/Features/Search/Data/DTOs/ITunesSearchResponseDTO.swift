import Foundation

struct ITunesSearchResponseDTO: Decodable, Sendable {
    let resultCount: Int?
    let results: [ITunesTrackDTO]
}

struct ITunesTrackDTO: Decodable, Sendable {
    let trackId: Int?
    let trackName: String?
    let artistName: String?
    let collectionName: String?
    let primaryGenreName: String?
    let releaseDate: String?
    let trackTimeMillis: Int?
    let trackPrice: Double?
    let currency: String?
    let artworkUrl100: String?
}

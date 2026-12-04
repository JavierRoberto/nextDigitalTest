import Foundation

enum TrackDTOMapper {
    private static let isoWithFractionalSeconds = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    private static let isoStandard = Date.ISO8601FormatStyle(includingFractionalSeconds: false)

    static func map(_ dtos: [ITunesTrackDTO]) -> [Track] {
        var seenIDs = Set<Int>()
        return dtos.compactMap { dto in
            guard let track = map(dto), seenIDs.insert(track.id).inserted else {
                return nil
            }
            return track
        }
    }

    static func map(_ dto: ITunesTrackDTO) -> Track? {
        guard
            let id = dto.trackId,
            let title = dto.trackName,
            !title.isEmpty,
            let artistName = dto.artistName,
            !artistName.isEmpty
        else {
            return nil
        }

        let thumbnailURL = dto.artworkUrl100.flatMap(URL.init(string:))
        let largeArtworkURL = dto.artworkUrl100
            .map { $0.replacingOccurrences(of: "100x100", with: "600x600") }
            .flatMap(URL.init(string:))

        let validPrice: Double? = if let price = dto.trackPrice, price >= 0 {
            price
        } else {
            nil
        }

        let validDuration: Int? = if let duration = dto.trackTimeMillis, duration > 0 {
            duration
        } else {
            nil
        }

        return Track(
            id: id,
            title: title,
            artistName: artistName,
            albumName: nonEmpty(dto.collectionName),
            genre: nonEmpty(dto.primaryGenreName),
            releaseDate: dto.releaseDate.flatMap(parseISODate),
            durationMillis: validDuration,
            price: validPrice,
            currency: nonEmpty(dto.currency),
            artworkThumbnailURL: thumbnailURL,
            artworkLargeURL: largeArtworkURL ?? thumbnailURL
        )
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private static func parseISODate(_ value: String) -> Date? {
        if let date = try? isoWithFractionalSeconds.parse(value) {
            return date
        }
        return try? isoStandard.parse(value)
    }
}

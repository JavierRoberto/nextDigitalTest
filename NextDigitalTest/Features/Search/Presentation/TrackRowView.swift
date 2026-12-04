import SwiftUI

struct TrackRowView: View {
    let track: Track

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            ArtworkImageView(
                url: track.artworkThumbnailURL,
                size: DesignTokens.Artwork.thumbnailSize,
                cornerRadius: DesignTokens.Radius.sm
            )

            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(track.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(subtitleText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if let metadata = metadataText {
                    Text(metadata)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, DesignTokens.Spacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("track_row_\(track.id)")
    }

    private var subtitleText: String {
        if let album = track.albumName {
            return "\(track.artistName) · \(album)"
        }
        return track.artistName
    }

    private var metadataText: String? {
        let parts = [
            track.genre,
            TrackFormatters.duration(fromMillis: track.durationMillis)
        ].compactMap { $0 }

        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

#if DEBUG
#Preview {
    List {
        TrackRowView(
            track: Track(
                id: 1,
                title: "Bohemian Rhapsody",
                artistName: "Queen",
                albumName: "A Night at the Opera",
                genre: "Rock",
                releaseDate: Date(timeIntervalSince1970: 183_945_600),
                durationMillis: 354_000,
                price: 1.29,
                currency: "EUR",
                artworkThumbnailURL: nil,
                artworkLargeURL: nil
            )
        )
    }
    .listStyle(.plain)
}
#endif

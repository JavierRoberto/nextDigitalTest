import SwiftUI

struct TrackDetailView: View {
    let track: Track

    var body: some View {
        ScrollView {
            VStack(spacing: DesignTokens.Spacing.xl) {
                headerSection
                metadataSection
            }
            .padding(DesignTokens.Spacing.lg)
        }
        .background(Color(.systemBackground))
        .navigationTitle("Detalle")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerSection: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            ArtworkImageView(
                url: track.artworkLargeURL ?? track.artworkThumbnailURL,
                size: DesignTokens.Artwork.detailSize,
                cornerRadius: DesignTokens.Radius.lg
            )
            .shadow(color: .black.opacity(0.12), radius: 12, y: 6)

            VStack(spacing: DesignTokens.Spacing.xs) {
                Text(track.title)
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("track_detail_title")

                Text(track.artistName)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("track_detail_artist")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(metadataItems.enumerated()), id: \.offset) { index, item in
                metadataRow(title: item.title, value: item.value)
                if index < metadataItems.count - 1 {
                    Divider()
                }
            }
        }
        .padding(.horizontal, DesignTokens.Spacing.lg)
        .padding(.vertical, DesignTokens.Spacing.sm)
        .background(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.md, style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
    }

    private func metadataRow(title: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.md) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer(minLength: DesignTokens.Spacing.sm)

            Text(value)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, DesignTokens.Spacing.md)
        .accessibilityElement(children: .combine)
    }

    private var metadataItems: [(title: String, value: String)] {
        [
            ("Álbum", track.albumName ?? "No disponible"),
            ("Género", track.genre ?? "No disponible"),
            ("Duración", TrackFormatters.duration(fromMillis: track.durationMillis) ?? "No disponible"),
            ("Lanzamiento", TrackFormatters.releaseDate(track.releaseDate) ?? "No disponible"),
            ("Precio", TrackFormatters.price(track.price, currencyCode: track.currency) ?? "No disponible")
        ]
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        TrackDetailView(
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
}
#endif

import Foundation

enum TrackFormatters {
    private static let spanishLocale = Locale(identifier: "es_ES")

    static func duration(fromMillis millis: Int?) -> String? {
        guard let millis, millis > 0 else { return nil }
        let totalSeconds = millis / 1_000
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    static func releaseDate(_ date: Date?) -> String? {
        guard let date else { return nil }
        return date.formatted(
            Date.FormatStyle(date: .long, time: .omitted, locale: spanishLocale)
        )
    }

    static func price(_ amount: Double?, currencyCode: String?) -> String? {
        guard let amount, amount >= 0 else { return nil }
        let code = currencyCode ?? "USD"
        return amount.formatted(
            .currency(code: code).locale(spanishLocale)
        )
    }
}

import Foundation

/// The language used for movie display metadata, independent of viewing region.
enum MovieContentLocale: String, CaseIterable, Sendable {
    case english = "en-US"
    case spanish = "es-ES"

    init(effectiveLocale: Locale) {
        self = effectiveLocale.language.languageCode?.identifier == "es" ? .spanish : .english
    }

    /// Two letters, such as `es`.
    var languageCode: String {
        String(rawValue.prefix(2))
    }

    var locale: Locale {
        Locale(identifier: rawValue)
    }
}

struct MovieDisplayMetadata: Equatable, Sendable {
    let movieID: Int
    let title: String
    let genreNames: [Int: String]
}

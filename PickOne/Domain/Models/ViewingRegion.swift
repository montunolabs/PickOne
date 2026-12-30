import Foundation

/// The country where the viewer intends to watch.
struct ViewingRegion: Hashable, Sendable {
    let code: String

    init(code: String) {
        self.code = code.uppercased()
    }

    static let spain = ViewingRegion(code: "ES")

    /// The countries whose services TMDB lists (`watch/providers/regions`),
    /// without Fiji and Guadeloupe, which had none on 2026-12-29.
    static let supported: Set<ViewingRegion> = Set(
        """
        AD AE AG AL AO AR AT AU AZ BA BB BE BF BG BH BM BO BR BS BY BZ CA CD CH CI CL CM CO
        CR CU CV CY CZ DE DK DO DZ EC EE EG ES FI FR GB GF GH GI GQ GR GT GY HK HN HR HU ID
        IE IL IN IQ IS IT JM JO JP KE KR KW LB LC LI LT LU LV LY MA MC MD ME MG MK ML MT MU
        MW MX MY MZ NE NG NI NL NO NZ OM PA PE PF PG PH PK PL PS PT PY QA RO RS RU SA SC SE
        SG SI SK SM SN SV TC TD TH TN TR TT TW TZ UA UG US UY VA VE XK YE ZA ZM ZW
        """
        .split(whereSeparator: \.isWhitespace)
        .map { ViewingRegion(code: String($0)) }
    )

    var isSupported: Bool {
        Self.supported.contains(self)
    }

    /// The country proposed to a new viewer, who can change it.
    static func suggested(for locale: Locale) -> ViewingRegion {
        guard let code = locale.region?.identifier else { return .spain }
        let region = ViewingRegion(code: code)
        return region.isSupported ? region : .spain
    }
}

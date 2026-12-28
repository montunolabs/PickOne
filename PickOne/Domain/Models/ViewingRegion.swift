/// The country where the viewer intends to watch.
struct ViewingRegion: Hashable, Sendable {
    let code: String

    init(code: String) {
        self.code = code.uppercased()
    }

    static let spain = ViewingRegion(code: "ES")

    /// The region of a viewer who has not completed a profile yet.
    static let launchDefault = spain

    /// The only list of countries PickOne accepts. A country also needs a
    /// calibration catalog and content language before it is added here.
    static let supported: Set<ViewingRegion> = [spain]

    var isSupported: Bool {
        Self.supported.contains(self)
    }
}

protocol ViewerProfileRepository: Sendable {
    func loadState() async -> ViewerProfileLoadState
    func beginFirstOnboarding(
        catalog: CalibrationCatalog,
        region: ViewingRegion
    ) async throws -> FirstOnboardingDraft
    func saveFirstOnboardingDraft(_ draft: FirstOnboardingDraft) async throws
    func beginCalibration(
        from draft: FirstOnboardingDraft,
        snapshot: CalibrationCatalogSnapshot?
    ) async throws -> FirstOnboardingDraft
    func completeFirstOnboarding() async throws -> ViewerProfile
    func beginRecalibration(snapshot: CalibrationCatalogSnapshot) async throws -> RecalibrationDraft
    func saveRecalibrationDraft(_ draft: RecalibrationDraft) async throws
    func completeRecalibration() async throws -> ViewerProfile
    func updateServices(
        _ services: [StreamingService],
        region: ViewingRegion
    ) async throws -> ViewerProfile
    func resetDraft() async throws
    func resetProfileAndDraft() async throws
}

enum ViewerProfileRepositoryError: Error, Equatable, Sendable {
    case invalidStoredState
    case invalidTransition
    case validation(ViewerProfileValidationError)
    case encodingFailed
    case storageFailed
}

protocol ManageViewerProfileUseCase: Sendable {
    var catalog: CalibrationCatalog { get }

    func loadState() async -> ViewerProfileLoadState
    func beginFirstOnboarding() async throws -> FirstOnboardingDraft
    func selectRegion(
        _ region: ViewingRegion,
        in draft: FirstOnboardingDraft
    ) async throws -> FirstOnboardingDraft
    func selectServices(
        _ services: [StreamingService],
        in draft: FirstOnboardingDraft
    ) async throws -> FirstOnboardingDraft
    func beginCalibration(
        from draft: FirstOnboardingDraft,
        snapshot: CalibrationCatalogSnapshot?
    ) async throws -> FirstOnboardingDraft
    func react(
        _ reaction: CalibrationReaction,
        in draft: FirstOnboardingDraft
    ) async throws -> FirstOnboardingDraft
    func react(
        _ reaction: CalibrationReaction,
        in draft: RecalibrationDraft
    ) async throws -> RecalibrationDraft
    func goBack(in draft: FirstOnboardingDraft) async throws -> FirstOnboardingDraft
    func goBack(in draft: RecalibrationDraft) async throws -> RecalibrationDraft
    func acceptOptionalExtension(in draft: FirstOnboardingDraft) async throws -> FirstOnboardingDraft
    func acceptOptionalExtension(in draft: RecalibrationDraft) async throws -> RecalibrationDraft
    func continueWithLowSignals(in draft: FirstOnboardingDraft) async throws -> FirstOnboardingDraft
    func completeFirstOnboarding() async throws -> ViewerProfile
    func beginRecalibration(snapshot: CalibrationCatalogSnapshot) async throws -> RecalibrationDraft
    func completeRecalibration() async throws -> ViewerProfile
    func updateServices(
        _ services: [StreamingService],
        region: ViewingRegion
    ) async throws -> ViewerProfile
    func resetDraft() async throws
    func resetProfileAndDraft() async throws
}

struct ManageViewerProfile: ManageViewerProfileUseCase {
    let catalog: CalibrationCatalog
    private let repository: ViewerProfileRepository
    private let suggestedRegion: ViewingRegion
    private let storeCountry: (any StoreCountryRepository)?

    init(
        repository: ViewerProfileRepository,
        catalog: CalibrationCatalog,
        suggestedRegion: ViewingRegion,
        storeCountry: (any StoreCountryRepository)? = nil
    ) {
        self.repository = repository
        self.catalog = catalog
        self.suggestedRegion = suggestedRegion
        self.storeCountry = storeCountry
    }

    func loadState() async -> ViewerProfileLoadState {
        await repository.loadState()
    }

    func beginFirstOnboarding() async throws -> FirstOnboardingDraft {
        let region = await storeCountry?.region() ?? suggestedRegion
        return try await repository.beginFirstOnboarding(catalog: catalog, region: region)
    }

    /// A service belongs to one country, so the selection starts again.
    func selectRegion(
        _ region: ViewingRegion,
        in draft: FirstOnboardingDraft
    ) async throws -> FirstOnboardingDraft {
        guard region != draft.region else { return draft }
        var updated = draft
        updated.region = region
        updated.selectedServices = []
        try await repository.saveFirstOnboardingDraft(updated)
        return updated
    }

    func selectServices(
        _ services: [StreamingService],
        in draft: FirstOnboardingDraft
    ) async throws -> FirstOnboardingDraft {
        var updated = draft
        updated.selectedServices = try validatedServices(services)
        try await repository.saveFirstOnboardingDraft(updated)
        return updated
    }

    func beginCalibration(
        from draft: FirstOnboardingDraft,
        snapshot: CalibrationCatalogSnapshot?
    ) async throws -> FirstOnboardingDraft {
        guard !draft.selectedServices.isEmpty else {
            throw ViewerProfileRepositoryError.validation(.emptyServiceSelection)
        }
        return try await repository.beginCalibration(
            from: draft,
            snapshot: snapshot
        )
    }

    func react(
        _ reaction: CalibrationReaction,
        in draft: FirstOnboardingDraft
    ) async throws -> FirstOnboardingDraft {
        let progress = try advancedProgress(
            reaction: reaction,
            position: draft.currentCatalogPosition,
            reactions: draft.reactions,
            optionalExtensionAccepted: draft.optionalExtensionAccepted,
            catalog: draft.catalog
        )
        var updated = draft
        updated.step = firstStep(for: progress.destination)
        updated.reactions = progress.reactions
        updated.currentCatalogPosition = progress.position
        try await repository.saveFirstOnboardingDraft(updated)
        return updated
    }

    func react(
        _ reaction: CalibrationReaction,
        in draft: RecalibrationDraft
    ) async throws -> RecalibrationDraft {
        let progress = try advancedProgress(
            reaction: reaction,
            position: draft.currentCatalogPosition,
            reactions: draft.reactions,
            optionalExtensionAccepted: draft.optionalExtensionAccepted,
            catalog: draft.catalog
        )
        let updated = RecalibrationDraft(
            catalog: draft.catalog,
            reactions: progress.reactions,
            currentCatalogPosition: progress.position,
            optionalExtensionAccepted: draft.optionalExtensionAccepted
        )
        try await repository.saveRecalibrationDraft(updated)
        return updated
    }

    func goBack(in draft: FirstOnboardingDraft) async throws -> FirstOnboardingDraft {
        var updated = draft
        if draft.currentCatalogPosition == 0 {
            updated.step = .services
        } else {
            updated.step = .calibration
            updated.currentCatalogPosition -= 1
        }
        try await repository.saveFirstOnboardingDraft(updated)
        return updated
    }

    func goBack(in draft: RecalibrationDraft) async throws -> RecalibrationDraft {
        guard draft.currentCatalogPosition > 0 else { return draft }
        let updated = RecalibrationDraft(
            catalog: draft.catalog,
            reactions: draft.reactions,
            currentCatalogPosition: draft.currentCatalogPosition - 1,
            optionalExtensionAccepted: draft.optionalExtensionAccepted
        )
        try await repository.saveRecalibrationDraft(updated)
        return updated
    }

    func acceptOptionalExtension(in draft: FirstOnboardingDraft) async throws -> FirstOnboardingDraft {
        var updated = draft
        updated.step = .calibration
        updated.optionalExtensionAccepted = true
        try await repository.saveFirstOnboardingDraft(updated)
        return updated
    }

    func acceptOptionalExtension(in draft: RecalibrationDraft) async throws -> RecalibrationDraft {
        let updated = RecalibrationDraft(
            catalog: draft.catalog,
            reactions: draft.reactions,
            currentCatalogPosition: draft.currentCatalogPosition,
            optionalExtensionAccepted: true
        )
        try await repository.saveRecalibrationDraft(updated)
        return updated
    }

    func continueWithLowSignals(in draft: FirstOnboardingDraft) async throws -> FirstOnboardingDraft {
        var updated = draft
        updated.step = .completion
        try await repository.saveFirstOnboardingDraft(updated)
        return updated
    }

    func completeFirstOnboarding() async throws -> ViewerProfile {
        try await repository.completeFirstOnboarding()
    }

    func beginRecalibration(
        snapshot: CalibrationCatalogSnapshot
    ) async throws -> RecalibrationDraft {
        try await repository.beginRecalibration(snapshot: snapshot)
    }

    func completeRecalibration() async throws -> ViewerProfile {
        try await repository.completeRecalibration()
    }

    func updateServices(
        _ services: [StreamingService],
        region: ViewingRegion
    ) async throws -> ViewerProfile {
        try await repository.updateServices(validatedServices(services), region: region)
    }

    func resetDraft() async throws {
        try await repository.resetDraft()
    }

    func resetProfileAndDraft() async throws {
        try await repository.resetProfileAndDraft()
    }

    private func advancedProgress(
        reaction: CalibrationReaction,
        position: Int,
        reactions: [Int: CalibrationReaction],
        optionalExtensionAccepted: Bool,
        catalog: CalibrationCatalog
    ) throws -> (
        position: Int,
        reactions: [Int: CalibrationReaction],
        destination: CalibrationDestination
    ) {
        guard catalog.movies.indices.contains(position) else {
            throw ViewerProfileRepositoryError.validation(.invalidCatalogPosition)
        }
        var updatedReactions = reactions
        updatedReactions[catalog.movies[position].id] = reaction
        let updatedPosition = position + 1
        return (
            updatedPosition,
            updatedReactions,
            CalibrationFlow.destination(
                position: updatedPosition,
                reactions: updatedReactions,
                optionalExtensionAccepted: optionalExtensionAccepted,
                catalog: catalog
            )
        )
    }

    private func firstStep(for destination: CalibrationDestination) -> FirstOnboardingStep {
        switch destination {
            case .movie: .calibration
            case .lowSignalDecision: .lowSignalDecision
            case .completion: .completion
        }
    }

    private func validatedServices(
        _ services: [StreamingService]
    ) throws -> [StreamingService] {
        do {
            try ViewerProfileValidator.validateServices(services)
        } catch let error as ViewerProfileValidationError {
            throw ViewerProfileRepositoryError.validation(error)
        }
        return services.inProductOrder()
    }
}

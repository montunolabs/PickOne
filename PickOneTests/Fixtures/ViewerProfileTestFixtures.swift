@testable import PickOne

enum ViewerProfileTestFixtures {
    static let catalog = CalibrationCatalog.spainHouseholdV1

    static func reactions(
        count: Int,
        reaction: CalibrationReaction = .loveIt
    ) -> [Int: CalibrationReaction] {
        Dictionary(
            uniqueKeysWithValues: catalog.movies.prefix(count).map { ($0.id, reaction) }
        )
    }

    static func firstDraft(
        step: FirstOnboardingStep = .completion,
        services: [StreamingService] = [.netflix],
        reactionCount: Int = 8,
        position: Int = 8,
        extensionAccepted: Bool = false
    ) -> FirstOnboardingDraft {
        FirstOnboardingDraft(
            catalogID: catalog.id,
            step: step,
            selectedServices: services,
            reactions: reactions(count: reactionCount),
            currentCatalogPosition: position,
            optionalExtensionAccepted: extensionAccepted
        )
    }

    static func recalibrationDraft(
        reactionCount: Int = 8,
        position: Int = 8,
        extensionAccepted: Bool = false
    ) -> RecalibrationDraft {
        RecalibrationDraft(
            catalogID: catalog.id,
            reactions: reactions(count: reactionCount, reaction: .likeIt),
            currentCatalogPosition: position,
            optionalExtensionAccepted: extensionAccepted
        )
    }

    static func completedProfile(
        in repository: DefaultViewerProfileRepository,
        services: [StreamingService] = [.netflix]
    ) async throws -> ViewerProfile {
        _ = try await repository.beginFirstOnboarding(catalog: catalog, region: .spain)
        try await repository.saveFirstOnboardingDraft(
            firstDraft(services: services)
        )
        return try await repository.completeFirstOnboarding()
    }
}

/// Most tests are not about the country, so they use Spain.
extension FirstOnboardingDraft {
    static func empty(catalog: CalibrationCatalog) -> FirstOnboardingDraft {
        .empty(catalog: catalog, region: .spain)
    }

    init(
        catalogID: CalibrationCatalogID,
        step: FirstOnboardingStep,
        selectedServices: [StreamingService],
        reactions: [Int: CalibrationReaction],
        currentCatalogPosition: Int,
        optionalExtensionAccepted: Bool,
        isCatalogFrozen: Bool? = nil
    ) {
        self.init(
            catalogID: catalogID,
            step: step,
            region: .spain,
            selectedServices: selectedServices,
            reactions: reactions,
            currentCatalogPosition: currentCatalogPosition,
            optionalExtensionAccepted: optionalExtensionAccepted,
            isCatalogFrozen: isCatalogFrozen
        )
    }
}

extension ViewerProfileRepository {
    func beginFirstOnboarding(catalog: CalibrationCatalog) async throws -> FirstOnboardingDraft {
        try await beginFirstOnboarding(catalog: catalog, region: .spain)
    }

    func updateServices(_ services: [StreamingService]) async throws -> ViewerProfile {
        try await updateServices(services, region: .spain)
    }
}

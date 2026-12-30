@testable import PickOne
import Testing

@Suite("Manage viewer profile tests")
struct ManageViewerProfileTests {
    @Test("service selection rejects invalid services and requires one before calibration")
    func serviceValidation() async throws {
        let (repository, sut) = makeSUT()
        let draft = try await sut.beginFirstOnboarding()

        await #expect(throws: ViewerProfileRepositoryError.validation(.emptyServiceSelection)) {
            _ = try await sut.beginCalibration(
                from: draft,
                snapshot: CalibrationCatalogTestFixtures.snapshot()
            )
        }

        let unsupported = StreamingService(
            providerID: 0,
            name: "Unsupported",
            productOrder: 0
        )
        await #expect(throws: ViewerProfileRepositoryError.validation(.unsupportedService)) {
            _ = try await sut.selectServices([unsupported], in: draft)
        }
        #expect(await repository.loadState() == .firstOnboarding(draft))
    }

    @Test("Back preserves answers and replacing a reaction recalculates raw signals")
    func backRevision() async throws {
        let (_, sut) = makeSUT()
        var draft = try await sut.beginFirstOnboarding()
        draft = try await sut.selectServices([.netflix], in: draft)
        draft = try await sut.beginCalibration(
            from: draft,
            snapshot: CalibrationCatalogTestFixtures.snapshot()
        )
        draft = try await sut.react(.loveIt, in: draft)
        #expect(draft.currentCatalogPosition == 1)
        #expect(draft.informativeSignalCount == 1)

        draft = try await sut.goBack(in: draft)
        #expect(draft.currentCatalogPosition == 0)
        #expect(draft.reactions[238] == .loveIt)

        draft = try await sut.react(.haveNotSeenIt, in: draft)
        #expect(draft.currentCatalogPosition == 1)
        #expect(draft.reactions[238] == .haveNotSeenIt)
        #expect(draft.informativeSignalCount == 0)
    }

    @Test("zero-signal normal flow can explicitly continue and complete")
    func lowSignalContinue() async throws {
        let (_, sut) = makeSUT()
        var draft = try await sut.beginFirstOnboarding()
        draft = try await sut.selectServices([.netflix], in: draft)
        draft = try await sut.beginCalibration(
            from: draft,
            snapshot: CalibrationCatalogTestFixtures.snapshot()
        )

        for _ in 0 ..< CalibrationFlow.normalLimit {
            draft = try await sut.react(.doNotKnowIt, in: draft)
        }
        #expect(draft.step == .lowSignalDecision)
        #expect(draft.informativeSignalCount == 0)

        draft = try await sut.continueWithLowSignals(in: draft)
        #expect(draft.step == .completion)
        let profile = try await sut.completeFirstOnboarding()
        #expect(profile.informativeSignalCount == 0)
    }

    @Test("optional extension answers remain bounded and can complete at exhaustion")
    func optionalExtensionExhaustion() async throws {
        let (_, sut) = makeSUT()
        var draft = try await sut.beginFirstOnboarding()
        draft = try await sut.selectServices([.netflix], in: draft)
        draft = try await sut.beginCalibration(
            from: draft,
            snapshot: CalibrationCatalogTestFixtures.snapshot()
        )
        for _ in 0 ..< CalibrationFlow.normalLimit {
            draft = try await sut.react(.doNotKnowIt, in: draft)
        }
        draft = try await sut.acceptOptionalExtension(in: draft)
        for _ in 0 ..< 6 {
            draft = try await sut.react(.doNotKnowIt, in: draft)
        }

        #expect(draft.step == .completion)
        #expect(draft.currentCatalogPosition == 21)
        #expect(draft.reactions.count == 21)
    }

    @Test("another country starts the service selection again and stays in the profile")
    func selectingACountry() async throws {
        let repository = LocalViewerProfileRepositoryAdapter(
            repository: LocalViewerStateRepository(
                fileStore: InMemoryLocalViewerStateFileStore(),
                legacySource: InMemoryLegacyViewerStateSource()
            )
        )
        let mexico = ViewingRegion(code: "MX")
        let sut = ManageViewerProfile(
            repository: repository,
            catalog: ViewerProfileTestFixtures.catalog,
            suggestedRegion: mexico
        )
        var draft = try await sut.beginFirstOnboarding()
        #expect(draft.region == mexico)

        draft = try await sut.selectServices([.netflix], in: draft)
        #expect(try await sut.selectRegion(mexico, in: draft).selectedServices == [.netflix])
        draft = try await sut.selectRegion(ViewingRegion(code: "US"), in: draft)
        #expect(draft.selectedServices.isEmpty)
        #expect(await repository.loadState() == .firstOnboarding(draft))

        draft = try await sut.selectServices([.netflix], in: draft)
        draft = try await sut.beginCalibration(
            from: draft,
            snapshot: CalibrationCatalogTestFixtures.snapshot(region: "US", locale: "en-US")
        )
        for _ in 0 ..< 8 {
            draft = try await sut.react(.loveIt, in: draft)
        }
        #expect(try await sut.completeFirstOnboarding().region.code == "US")

        let moved = try await sut.updateServices([.disneyPlus], region: mexico)
        #expect(moved.region == mexico)
        #expect(await repository.loadState() == .completed(profile: moved, recalibrationDraft: nil))
        await #expect(throws: ViewerProfileRepositoryError.validation(.unsupportedRegion)) {
            _ = try await sut.updateServices([.netflix], region: ViewingRegion(code: "XX"))
        }
    }

    private func makeSUT() -> (
        repository: DefaultViewerProfileRepository,
        useCase: ManageViewerProfile
    ) {
        let repository = DefaultViewerProfileRepository(
            store: InMemoryViewerProfileDataStore()
        )
        return (
            repository,
            ManageViewerProfile(
                repository: repository,
                catalog: ViewerProfileTestFixtures.catalog,
                suggestedRegion: .spain
            )
        )
    }
}

import Foundation
@testable import PickOne
import Testing

/// The published app keeps Picks but records no pilot measurement.
struct UnmeasuredViewingDecisionTests {
    @Test("browsing and searching write nothing")
    func activityIsNotStored() async throws {
        let store = MemoryViewingDecisionStore()
        let repository = LocalViewingDecisionRepository(store: store, recordsMeasurement: false)
        let surface = try ViewingDecisionTestFixtures.surface()

        let activity: [ViewingDecisionAction] = [
            .activate(surface), .observe(surface), .refresh(surface), .leaveSurface, .pause,
        ]
        for action in activity {
            _ = try await repository.apply(operation(action, 0))
        }
        _ = try await repository.apply(operation(.alreadyWatched(DecisionSessionID(), movieID: 1), 1))
        let id = UUID()
        _ = try await repository.apply(ViewingDecisionOperation(
            id: id,
            action: .search(PilotSearchEvidence(
                id: id, recordedAt: .now, duration: 1, stage: .normal, outcome: .usable
            )),
            moment: ViewingDecisionTestFixtures.moment(2)
        ))

        #expect(store.active == nil)
        #expect(try await repository.snapshot() == ViewingDecisionState())
    }

    @Test("a Pick is kept without session or timing, and can be cancelled")
    func pickWithoutMeasurement() async throws {
        let store = MemoryViewingDecisionStore()
        let repository = LocalViewingDecisionRepository(store: store, recordsMeasurement: false)
        let surface = try ViewingDecisionTestFixtures.surface()
        _ = try await repository.apply(operation(.activate(surface), 0))
        _ = try await repository.apply(operation(
            .pick(surface.recommendations[0], snapshot: surface, isVisible: true), 5
        ))

        let reopened = LocalViewingDecisionRepository(store: store, recordsMeasurement: false)
        let state = try await reopened.snapshot()
        let decision = try #require(state.activeDecision)
        #expect(decision.recommendation == surface.recommendations[0])
        #expect(decision.sessionID == nil)
        #expect(decision.timing == .unavailable)
        #expect(state.sessions.isEmpty)

        _ = try await reopened.apply(operation(.cancel(decision.id), 6))
        #expect(try await reopened.snapshot().activeDecision == nil)
    }

    @Test("a Pick can still be confirmed and rated")
    func confirmation() async throws {
        let harness = try await ConfirmationHarness.make()
        let repository = LocalViewingDecisionRepository(store: harness.decisionFiles, recordsMeasurement: false)
        let metadata = harness.metadata
        let now = harness.now
        let coordinator = ConfirmViewingDecision(
            decisions: repository, viewerState: harness.viewerRepository(),
            metadata: { _ in metadata }, moment: { now }
        )

        try await coordinator.confirm(harness.decisionID, operationID: UUID())
        try await coordinator.confirm(harness.decisionID, operationID: UUID(), reaction: .loveIt)

        let decision = try #require(try await repository.snapshot().decisions.first)
        #expect(decision.status == .confirmedWatched)
        #expect(decision.satisfaction == .loveIt)
        #expect(try await harness.viewerRepository().state(movieID: 1)?.pickOneProvenance != nil)
    }

    @Test("a session left by a measured build still ends")
    func leftoverSessionEnds() async throws {
        let store = MemoryViewingDecisionStore()
        let surface = try ViewingDecisionTestFixtures.surface()
        _ = try await LocalViewingDecisionRepository(store: store).apply(operation(.activate(surface), 0))

        let repository = LocalViewingDecisionRepository(store: store, recordsMeasurement: false)
        #expect(try await repository.snapshot().openSession != nil)
        _ = try await repository.apply(operation(.expire, 1800))

        #expect(try await repository.snapshot().openSession == nil)
    }

    private func operation(_ action: ViewingDecisionAction, _ seconds: Double) -> ViewingDecisionOperation {
        ViewingDecisionOperation(action: action, moment: ViewingDecisionTestFixtures.moment(seconds))
    }
}

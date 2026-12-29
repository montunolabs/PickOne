import Foundation

@MainActor
final class CalibrationCatalogFlowCoordinator {
    private let resolver: ResolveCalibrationCatalogUseCase
    private let locale: String
    private let now: @Sendable () -> Date
    private var deadline: Date?
    private var resolutionTask: Task<CalibrationCatalogResolution, Error>?

    init(
        resolver: ResolveCalibrationCatalogUseCase,
        contentLocale: MovieContentLocale,
        now: @escaping @Sendable () -> Date
    ) {
        self.resolver = resolver
        locale = contentLocale.rawValue
        self.now = now
    }

    func prefetch(region: ViewingRegion) {
        if deadline == nil {
            deadline = now().addingTimeInterval(2)
        }
        let resolver = resolver
        let locale = locale
        Task { @concurrent in
            await resolver.prefetch(region: region.code, locale: locale)
        }
    }

    func resolve(region: ViewingRegion) async throws -> CalibrationCatalogResolution {
        if deadline == nil {
            prefetch(region: region)
        }
        let deadline = deadline ?? now()
        let resolver = resolver
        let locale = locale
        let task = Task { @concurrent in
            let resolution = try await resolver.execute(
                region: region.code,
                locale: locale,
                deadline: deadline
            )
            try Task.checkCancellation()
            return resolution
        }
        resolutionTask = task
        defer { resolutionTask = nil }
        return try await task.value
    }

    func completeFlow() {
        deadline = nil
    }

    func cancelWait() {
        resolutionTask?.cancel()
        resolutionTask = nil
    }

    func reset() {
        cancelWait()
        deadline = nil
    }
}

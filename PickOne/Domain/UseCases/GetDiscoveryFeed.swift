import Foundation

protocol GetDiscoveryFeedUseCase: Sendable {
    func execute(
        page: Int,
        contentLocale: MovieContentLocale,
        policy: CachePolicy
    ) async throws -> CacheResult<DiscoverySnapshot>
}

final class GetDiscoveryFeed: GetDiscoveryFeedUseCase, Sendable {
    private let repository: MovieRepository

    init(repository: MovieRepository) {
        self.repository = repository
    }

    func execute(
        page: Int,
        contentLocale: MovieContentLocale,
        policy: CachePolicy
    ) async throws -> CacheResult<DiscoverySnapshot> {
        let result = try await repository.getTopRated(
            page: page,
            contentLocale: contentLocale,
            policy: policy
        )
        let snapshot = DiscoverySnapshot(
            movies: result.value.movies,
            currentPage: result.value.page,
            hasMorePages: result.value.hasMorePages,
            asOf: Date()
        )
        return CacheResult(value: snapshot, isStale: result.isStale)
    }
}

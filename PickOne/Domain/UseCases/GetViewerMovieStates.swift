protocol GetViewerMovieStatesUseCase: Sendable {
    func execute() async throws -> [Int: ViewerMovieState]
}

struct GetViewerMovieStates: GetViewerMovieStatesUseCase {
    private let repository: any ViewerMovieStateRepository

    init(repository: any ViewerMovieStateRepository) {
        self.repository = repository
    }

    func execute() async throws -> [Int: ViewerMovieState] {
        let states = try await repository.snapshot().states
        return Dictionary(uniqueKeysWithValues: states.map { ($0.movieID, $0) })
    }
}

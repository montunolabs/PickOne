@testable import PickOne

actor ThemeRepositoryStub: MovieThemeRepository {
    private let keywordsByMovieID: [Int: Set<ThemeKeyword>]
    private let failingMovieIDs: Set<Int>
    private(set) var requestedMovieIDs: [Int] = []

    init(
        keywordsByMovieID: [Int: Set<ThemeKeyword>] = [:],
        failingMovieIDs: Set<Int> = []
    ) {
        self.keywordsByMovieID = keywordsByMovieID
        self.failingMovieIDs = failingMovieIDs
    }

    func getThemeKeywords(movieID: Int) async throws -> Set<ThemeKeyword> {
        requestedMovieIDs.append(movieID)
        if failingMovieIDs.contains(movieID) {
            throw ThemeRepositoryStubError.unavailable
        }
        return keywordsByMovieID[movieID] ?? []
    }
}

enum ThemeRepositoryStubError: Error { case unavailable }

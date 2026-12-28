import Foundation
import Observation

enum MyMoviesViewState: Equatable {
    case loading
    case empty
    case loaded([MyMoviesItemPresentation])
    case failure(String)
}

@MainActor
@Observable
final class MyMoviesViewModel {
    private let getMyMovies: any GetMyMoviesUseCase
    private let getMovieMetadata: (any GetCalibrationMovieMetadataUseCase)?
    private var posterURLs: [Int: URL] = [:]
    @ObservationIgnored private var activeLoadID = UUID()

    var confirmationModel: ViewingConfirmationViewModel?
    @ObservationIgnored private var reloadTask: Task<Void, Never>?

    func reloadAfterConfirmation() {
        reloadTask?.cancel()
        reloadTask = Task { await load() }
    }

    var state: MyMoviesViewState = .loading
    var filter = MyMoviesFilter.all

    var visibleItems: [MyMoviesItemPresentation] {
        guard case let .loaded(items) = state else { return [] }
        return items.filter { $0.filters.contains(filter) }
    }

    init(
        getMyMovies: any GetMyMoviesUseCase,
        getMovieMetadata: (any GetCalibrationMovieMetadataUseCase)? = nil
    ) {
        self.getMyMovies = getMyMovies
        self.getMovieMetadata = getMovieMetadata
    }

    func posterURL(for item: MyMoviesItemPresentation) -> URL? {
        item.posterURL ?? posterURLs[item.id]
    }

    /// Movies rated during calibration are saved without a poster.
    func loadPosterIfMissing(for item: MyMoviesItemPresentation) async {
        guard posterURL(for: item) == nil,
              let metadata = try? await getMovieMetadata?.execute(movieID: item.id) else { return }
        posterURLs[item.id] = ImageURLBuilder.posterURL(path: metadata.posterPath)
    }

    func load() async {
        let loadID = UUID()
        activeLoadID = loadID
        // Keeps the list and its position while it is read again.
        if case .loaded = state {} else { state = .loading }

        do {
            let movies = try await getMyMovies.execute()
            try Task.checkCancellation()
            guard activeLoadID == loadID else { return }
            let items = MyMoviesPresentationMapper.map(movies)
            state = items.isEmpty ? .empty : .loaded(items)
        } catch is CancellationError {
            return
        } catch {
            guard activeLoadID == loadID else { return }
            state = .failure(String(localized: "Your movies couldn't be loaded. Please try again."))
        }
    }
}

import Foundation

@MainActor
final class AppContainer {
    // MARK: - Infrastructure

    let imagePipeline = AppContainer.makeImagePipeline()

    // MARK: - Use Cases - Discovery

    let getDiscoveryFeed: GetDiscoveryFeedUseCase
    let getMovieDetail: GetMovieDetailUseCase
    let checkMovieAvailability: CheckMovieAvailabilityUseCase
    let preparePlaybackOptions: PreparePlaybackOptionsUseCase

    // MARK: - Use Cases - Watchlist

    let getWatchlist: GetWatchlistUseCase
    let setWatchlistMembership: SetWatchlistMembershipUseCase
    let getMyMovies: GetMyMoviesUseCase
    let getViewerMovieState: GetViewerMovieStateUseCase
    let updateViewerMovieState: UpdateViewerMovieStateUseCase
    let updateHomeViewerMovieState: UpdateViewerMovieStateUseCase

    // MARK: - Use Cases - Search

    let searchMovies: SearchMoviesUseCase
    let searchHistory: SearchHistoryUseCase

    // MARK: - Use Cases - Recommendations

    let getChatRecommendations: GetChatRecommendationsUseCase
    let threeForTonight: any ThreeForTonightUseCase

    // MARK: - Use Cases - Viewer Profile

    let manageViewerProfile: ManageViewerProfileUseCase
    let getViewerStateRecoveryNotice: GetViewerStateRecoveryNoticeUseCase
    let resetUnrecoverableViewerState: ResetUnrecoverableViewerStateUseCase
    let resolveCalibrationCatalog: ResolveCalibrationCatalogUseCase

    // MARK: - ViewModels

    let discoveryViewModel: DiscoveryViewModel
    let releaseWindowViewModel: ReleaseWindowViewModel
    let watchlistViewModel: WatchlistViewModel
    let searchViewModel: SearchViewModel
    let recommendationViewModel: RecommendationViewModel
    let homeDecisionViewModel: HomeDecisionViewModel
    let viewerProfileViewModel: ViewerProfileViewModel
    let myMoviesViewModel: MyMoviesViewModel
    let pilotInsightsViewModel: PilotInsightsViewModel
    let viewingConfirmationViewModel: ViewingConfirmationViewModel

    init() {
        let repositories = Self.makeRepositories()
        let measurement = Self.makeViewingDecisionRepository()
        let viewingDecisions = Self.makePickRepository(measurement)
        pilotInsightsViewModel = PilotInsightsViewModel(repository: measurement)
        let useCases = Self.makeUseCases(repositories: repositories, viewingDecisions: viewingDecisions)
        var movieDetailUseCase: any GetMovieDetailUseCase
        var availabilityUseCase: any CheckMovieAvailabilityUseCase
        var playbackOptionsUseCase: any PreparePlaybackOptionsUseCase
        var homeUseCase: any ThreeForTonightUseCase
        var homeViewerMovieStateUpdateUseCase: any UpdateViewerMovieStateUseCase

        if AppConfiguration.isUITesting {
            movieDetailUseCase = UITestingMovieDetailUseCase()
            availabilityUseCase = UITestingAvailabilityUseCase()
            playbackOptionsUseCase = UITestingPreparePlaybackOptionsUseCase()
            homeUseCase = AppConfiguration.usesHomeRecoveryScenarioForUITests
                && !AppConfiguration.usesHomeCompositionScenarioForUITests
                ? HomeRecoveryUITestingScenario.makeHomeUseCase()
                : UITestingThreeForTonightUseCase()
        } else {
            movieDetailUseCase = useCases.getMovieDetail
            availabilityUseCase = useCases.checkMovieAvailability
            playbackOptionsUseCase = useCases.preparePlaybackOptions
            homeUseCase = useCases.threeForTonight
        }
        if AppConfiguration.isUITesting {
            homeViewerMovieStateUpdateUseCase = UITestingHomeFeedbackUpdate(
                base: useCases.updateViewerMovieState,
                failsFirstUpdate: AppConfiguration.failsFirstHomeFeedbackForUITests
            )
        } else {
            homeViewerMovieStateUpdateUseCase = useCases.updateViewerMovieState
        }
        #if DEBUG
            if AppConfiguration.runsProgressiveRecallDeviceDiagnostics {
                movieDetailUseCase = useCases.getMovieDetail
                availabilityUseCase = useCases.checkMovieAvailability
                playbackOptionsUseCase = useCases.preparePlaybackOptions
                homeUseCase = Self.makeProgressiveRecallDiagnosticsUseCase(
                    repositories: repositories
                )
                homeViewerMovieStateUpdateUseCase = DisabledDiagnosticsViewerStateUpdate()
            }
        #endif

        getDiscoveryFeed = Self.makeDiscoveryFeed(useCases: useCases)
        getMovieDetail = movieDetailUseCase
        checkMovieAvailability = availabilityUseCase
        preparePlaybackOptions = playbackOptionsUseCase
        getWatchlist = useCases.getWatchlist
        setWatchlistMembership = useCases.setWatchlistMembership
        getMyMovies = useCases.getMyMovies
        getViewerMovieState = useCases.getViewerMovieState
        updateViewerMovieState = useCases.updateViewerMovieState
        updateHomeViewerMovieState = homeViewerMovieStateUpdateUseCase
        searchMovies = Self.makeSearchMovies(useCases: useCases)
        searchHistory = useCases.searchHistory
        getChatRecommendations = useCases.getChatRecommendations
        threeForTonight = homeUseCase
        manageViewerProfile = useCases.manageViewerProfile
        getViewerStateRecoveryNotice = useCases.getViewerStateRecoveryNotice
        resetUnrecoverableViewerState = useCases.resetUnrecoverableViewerState
        resolveCalibrationCatalog = useCases.resolveCalibrationCatalog
        releaseWindowViewModel = ReleaseWindowViewModel(repository: repositories.releaseWindow)
        discoveryViewModel = DiscoveryViewModel(getDiscoveryFeed: getDiscoveryFeed)
        let homeDecisionViewModel = Self.makeHomeDecisionModel(
            useCases: useCases, homeUseCase: homeUseCase, viewingDecisions: viewingDecisions
        )
        self.homeDecisionViewModel = homeDecisionViewModel
        watchlistViewModel = WatchlistViewModel(
            getWatchlist: useCases.getWatchlist,
            setMembership: useCases.setWatchlistMembership,
            eligibilityDidChange: { [weak homeDecisionViewModel] change in
                homeDecisionViewModel?.repair(after: change)
            }
        )
        searchViewModel = SearchViewModel(
            searchMovies: searchMovies,
            searchHistory: useCases.searchHistory
        )
        recommendationViewModel = RecommendationViewModel(
            getChatRecommendations: useCases.getChatRecommendations
        )
        viewerProfileViewModel = Self.makeViewerProfileModel(useCases: useCases)
        let myMovies = MyMoviesViewModel(getMyMovies: useCases.getMyMovies)
        viewingConfirmationViewModel = Self.makeConfirmationModel(
            decisions: viewingDecisions, viewerState: repositories.viewerState, movie: repositories.movie,
            home: homeDecisionViewModel, myMovies: myMovies
        )
        myMovies.confirmationModel = viewingConfirmationViewModel
        myMoviesViewModel = myMovies
    }
}

private extension AppContainer {
    static func makeImagePipeline() -> ImagePipeline {
        let imageCache = ImageCache()
        if AppConfiguration.usesHomeTwoProvidersForUITests || AppConfiguration.usesHomeFourProvidersForUITests {
            UITestingHomeArtwork.primeProviderLogos(in: imageCache)
        }
        if AppConfiguration.usesHomePosterScenarioForUITests {
            UITestingHomeArtwork.primePoster(in: imageCache)
        }
        if AppConfiguration.usesHomeBrightBackdropForUITests {
            UITestingHomeArtwork.primeBackdrop(in: imageCache, bright: true)
        }
        if AppConfiguration.usesHomeDarkBackdropForUITests {
            UITestingHomeArtwork.primeBackdrop(in: imageCache, bright: false)
        }
        return ImagePipeline(cache: imageCache)
    }

    static func makeHomeDecisionModel(
        useCases: UseCases,
        homeUseCase: any ThreeForTonightUseCase,
        viewingDecisions: any ViewingDecisionRepository
    ) -> HomeDecisionViewModel {
        let pickFeedbackSleep: @Sendable (Duration) async throws -> Void = { duration in
            // CI simulators are slow enough that a 3-second notice can vanish
            // before a UI journey looks for it. Keep it longer under UI tests.
            let uiTestingDuration = max(duration, .seconds(6))
            try await Task.sleep(for: AppConfiguration.holdsHomePickNoticeForUITests
                ? AppConfiguration.heldHomeNoticeDuration : AppConfiguration.isUITesting ? uiTestingDuration : duration)
        }
        return HomeDecisionViewModel(
            threeForTonight: homeUseCase,
            // UI journeys use fixture movie IDs. Hydrating them from live TMDB
            // replaces fixture titles with real ones and makes the tests
            // depend on the network.
            getMovieDisplayMetadata: AppConfiguration.isUITesting
                ? nil : useCases.getMovieDisplayMetadata,
            pickModel: HomePickViewModel(
                manage: ManageViewingDecision(repository: viewingDecisions),
                feedbackSleep: pickFeedbackSleep
            ),
            feedbackDuration: AppConfiguration.holdsHomePickNoticeForUITests
                ? AppConfiguration.heldHomeNoticeDuration : .seconds(3)
        )
    }

    struct Repositories {
        let movie: DefaultMovieRepository
        let calibrationMovieMetadata: DefaultCalibrationMetadataRepository
        let availability: DefaultAvailabilityRepository
        let viewerState: LocalViewerStateRepository
        let viewerProfile: LocalViewerProfileRepositoryAdapter
        let watchlist: LocalViewerStateWatchlistAdapter
        let searchHistory: DefaultSearchHistoryRepository
        let releaseWindow: UserDefaultsReleaseWindowRepository
        let recommendation: StubRecommendationRepository
        let decisionCandidate: DefaultDecisionCandidateRepository
        let decisionSet: DefaultDecisionSetRepository
        let calibrationCatalog: DefaultCalibrationCatalogRepository
        let availabilityClock: SystemAvailabilityClock
    }

    struct UseCases {
        let getDiscoveryFeed: GetDiscoveryFeed
        let getMovieDetail: GetMovieDetail
        let getMovieDisplayMetadata: GetMovieDisplayMetadata
        let checkMovieAvailability: CheckMovieAvailability
        let preparePlaybackOptions: PreparePlaybackOptions
        let getWatchlist: GetWatchlist
        let setWatchlistMembership: SetWatchlistMembership
        let getMyMovies: GetMyMovies
        let getViewerMovieState: GetViewerMovieState
        let updateViewerMovieState: UpdateViewerMovieState
        let searchMovies: SearchMovies
        let searchHistory: SearchHistory
        let getChatRecommendations: GetChatRecommendations
        let threeForTonight: ThreeForTonightCoordinator
        let manageViewerProfile: ManageViewerProfile
        let getCalibrationMovieMetadata: GetCalibrationMovieMetadata
        let getViewerStateRecoveryNotice: GetViewerStateRecoveryNotice
        let resetUnrecoverableViewerState: ResetUnrecoverableViewerState
        let resolveCalibrationCatalog: ResolveCalibrationCatalog
    }

    static func makeDiscoveryFeed(useCases: UseCases) -> any GetDiscoveryFeedUseCase {
        AppConfiguration.isUITesting ? UITestingDiscoveryFeedUseCase() : useCases.getDiscoveryFeed
    }

    static func makeSearchMovies(useCases: UseCases) -> any SearchMoviesUseCase {
        AppConfiguration.isUITesting ? UITestingSearchMoviesUseCase() : useCases.searchMovies
    }

    static func makeViewerProfileModel(useCases: UseCases) -> ViewerProfileViewModel {
        ViewerProfileViewModel(
            manageProfile: useCases.manageViewerProfile,
            getMovieMetadata: useCases.getCalibrationMovieMetadata,
            resolveCalibrationCatalog: useCases.resolveCalibrationCatalog,
            getRecoveryNotice: useCases.getViewerStateRecoveryNotice,
            resetUnrecoverableViewerState: useCases.resetUnrecoverableViewerState,
            resetsProfileForUITests: AppConfiguration.resetsViewerProfileForUITests
        )
    }

    static func makeConfirmationModel(
        decisions: any ViewingDecisionRepository, viewerState: any ViewingConfirmationMovieStateRepository,
        movie: any MovieRepository, home: HomeDecisionViewModel, myMovies: MyMoviesViewModel
    ) -> ViewingConfirmationViewModel {
        let runtimeID = UUID()
        let confirmation = ConfirmViewingDecision(
            decisions: decisions, viewerState: viewerState,
            metadata: { id in
                if ViewingConfirmationUITestingScenario.isEnabled {
                    return try ViewingConfirmationUITestingScenario.metadata(movieID: id)
                }
                let detail = try await movie.getMovieDetail(id: id, policy: .returnCacheElseLoad).value
                return try MovieFeedbackMetadata(
                    title: detail.title,
                    releaseYear: detail.releaseYear,
                    posterPath: detail.posterPath
                )
            },
            moment: { DecisionMoment(
                wall: ViewingConfirmationUITestingScenario.isEnabled ? ViewingConfirmationUITestingScenario
                    .now : Date(),
                monotonicSeconds: 0, runtimeID: runtimeID
            ) }
        )
        return ViewingConfirmationViewModel(
            coordinator: confirmation,
            now: { ViewingConfirmationUITestingScenario.isEnabled ? ViewingConfirmationUITestingScenario.now : Date() },
            refreshPickState: { [weak pickModel = home.pickModel] in try await pickModel?.refreshDecision() },
            didChange: { @MainActor [weak home, weak myMovies] in
                home?.load()
                myMovies?.reloadAfterConfirmation()
            }
        )
    }

    static func makePickRepository(_ measurement: LocalViewingDecisionRepository) -> any ViewingDecisionRepository {
        if AppConfiguration.isUITesting,
           ProcessInfo.processInfo.arguments.contains("-ui-testing-pick-cancel-fails-once")
        {
            return UITestingCancellationFailureRepository(base: measurement)
        }
        return measurement
    }

    static func makeViewingDecisionRepository() -> LocalViewingDecisionRepository {
        let store: any ViewingDecisionFileStore
        do {
            let directory: URL?
            if AppConfiguration.isUITesting {
                directory = try FileManager.default.url(
                    for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
                ).appending(path: "PickOne/UITesting/ViewingDecisions", directoryHint: .isDirectory)
                if AppConfiguration.resetsHomeRecoveryScenarioForUITests
                    || AppConfiguration.cleansHomeRecoveryScenarioForUITests,
                    let directory, FileManager.default.fileExists(atPath: directory.path(percentEncoded: false))
                {
                    try FileManager.default.removeItem(at: directory)
                }
            } else {
                directory = nil
            }
            store = try ApplicationSupportViewingDecisionStore(directory: directory)
        } catch {
            store = UnavailableViewingDecisionStore()
        }
        return LocalViewingDecisionRepository(store: store)
    }

    static func makeRepositories() -> Repositories {
        let httpClient = URLSessionHTTPClient(
            baseURL: AppConfiguration.tmdbBaseURL,
            defaultTimeout: AppConfiguration.defaultRequestTimeout
        )
        let movieClient = TMDBMovieCatalogClient(
            httpClient: httpClient,
            apiKey: AppConfiguration.tmdbAPIKey
        )
        let availabilityClock = SystemAvailabilityClock()
        let localStore = UserDefaultsLocalStore()
        let viewerStateFileStore: any LocalViewerStateFileStore
        let legacyViewerState: any LegacyViewerStateSource
        let legacyViewerStateResetter: (any LegacyViewerStateResetter)?
        if AppConfiguration.isUITesting {
            viewerStateFileStore = AppConfiguration.usesHomeRecoveryScenarioForUITests
                ? HomeRecoveryUITestingScenario.makeViewerStateFileStore()
                : UITestingViewerStateFileStore()
            legacyViewerState = UITestingEmptyLegacyViewerStateSource()
            legacyViewerStateResetter = nil
        } else {
            viewerStateFileStore =
                (try? ApplicationSupportViewerStateStore()) ??
                UnavailableLocalViewerStateFileStore()
            let persistedLegacyViewerState = UserDefaultsLegacyViewerStateSource()
            legacyViewerState = persistedLegacyViewerState
            legacyViewerStateResetter = persistedLegacyViewerState
        }
        let viewerState = LocalViewerStateRepository(
            fileStore: viewerStateFileStore,
            legacySource: legacyViewerState,
            legacyResetter: legacyViewerStateResetter
        )
        return Repositories(
            movie: DefaultMovieRepository(
                client: movieClient,
                cacheStore: MemoryCacheStore(),
                ttl: CacheTTL(
                    discovery: AppConfiguration.discoveryFeedCacheTTL,
                    detail: AppConfiguration.movieDetailCacheTTL,
                    similar: AppConfiguration.movieDetailCacheTTL,
                    credits: AppConfiguration.movieDetailCacheTTL
                )
            ),
            calibrationMovieMetadata: DefaultCalibrationMetadataRepository(
                client: TMDBCalibrationMovieMetadataClient(
                    httpClient: httpClient,
                    apiKey: AppConfiguration.tmdbAPIKey
                )
            ),
            availability: DefaultAvailabilityRepository(
                client: TMDBMovieAvailabilityClient(
                    httpClient: httpClient,
                    apiKey: AppConfiguration.tmdbAPIKey
                ),
                clock: availabilityClock
            ),
            viewerState: viewerState,
            viewerProfile: LocalViewerProfileRepositoryAdapter(
                repository: viewerState
            ),
            watchlist: LocalViewerStateWatchlistAdapter(
                repository: viewerState
            ),
            searchHistory: DefaultSearchHistoryRepository(localStore: localStore),
            releaseWindow: UserDefaultsReleaseWindowRepository(
                suiteName: AppConfiguration.isUITesting ? "PickOne.UITesting.ReleaseWindow" : nil
            ),
            recommendation: StubRecommendationRepository(),
            decisionCandidate: DefaultDecisionCandidateRepository(
                client: TMDBDecisionCandidateClient(
                    httpClient: httpClient,
                    apiKey: AppConfiguration.tmdbAPIKey
                )
            ),
            decisionSet: DefaultDecisionSetRepository(
                store: UserDefaultsDecisionSetDataStore()
            ),
            calibrationCatalog: makeCalibrationCatalogRepository(),
            availabilityClock: availabilityClock
        )
    }

    static func makeCalibrationCatalogRepository() -> DefaultCalibrationCatalogRepository {
        let remote: any CalibrationCatalogRemoteSource = if let endpoint = AppConfiguration
            .calibrationCatalogURL,
            let client = try? HTTPSCalibrationCatalogClient(endpoint: endpoint)
        {
            DefaultCalibrationCatalogRemoteSource(client: client)
        } else {
            UnavailableCatalogRemoteSource()
        }
        let cache: any CalibrationCatalogCacheStore =
            (try? CachesCalibrationCatalogStore()) ??
            UnavailableCalibrationCatalogCacheStore()
        let bundled: any BundledCalibrationCatalogSource = if let source =
            try? FileBundledCalibrationCatalogSource(
                resourceURL: Bundle.main.url(
                    forResource: "calibration-catalog-es-ES-v1",
                    withExtension: "json"
                )
            )
        {
            source
        } else {
            UnavailableBundledCatalogSource()
        }
        return DefaultCalibrationCatalogRepository(
            remote: remote,
            cache: cache,
            bundled: bundled
        )
    }

    #if DEBUG
        static func makeProgressiveRecallDiagnosticsUseCase(
            repositories: Repositories
        ) -> any ThreeForTonightUseCase {
            ProgressiveRecallDiagnosticsScenario.makeUseCase(
                candidateRepository: repositories.decisionCandidate,
                movieRepository: repositories.movie,
                availabilityRepository: repositories.availability
            )
        }
    #endif

    static func makeUseCases(repositories: Repositories, viewingDecisions: any ViewingDecisionRepository) -> UseCases {
        let checkAvailability = CheckMovieAvailability(
            repository: repositories.availability,
            getCurrentViewingContext: GetCurrentViewingContext(
                repository: repositories.viewerProfile
            )
        )
        let inputAssembler = AssembleDecisionEngineInput(
            candidateRepository: repositories.decisionCandidate,
            movieRepository: repositories.movie,
            availabilityRepository: repositories.availability
        )
        return UseCases(
            getDiscoveryFeed: GetDiscoveryFeed(repository: repositories.movie),
            getMovieDetail: GetMovieDetail(repository: repositories.movie),
            getMovieDisplayMetadata: GetMovieDisplayMetadata(repository: repositories.movie),
            checkMovieAvailability: checkAvailability,
            preparePlaybackOptions: PreparePlaybackOptions(
                checkAvailability: checkAvailability,
                clock: repositories.availabilityClock
            ),
            getWatchlist: GetWatchlist(repository: repositories.watchlist),
            setWatchlistMembership: SetWatchlistMembership(repository: repositories.watchlist),
            getMyMovies: GetMyMovies(repository: repositories.viewerState),
            getViewerMovieState: GetViewerMovieState(
                repository: repositories.viewerState
            ),
            updateViewerMovieState: UpdateViewerMovieState(
                repository: repositories.viewerState
            ),
            searchMovies: SearchMovies(
                movieRepository: repositories.movie,
                searchHistoryRepository: repositories.searchHistory
            ),
            searchHistory: SearchHistory(repository: repositories.searchHistory),
            getChatRecommendations: GetChatRecommendations(
                repository: repositories.recommendation,
                movieRepository: repositories.movie,
                minResults: AppConfiguration.minAIRecommendations,
                maxAllowedResults: AppConfiguration.maxAIRecommendations
            ),
            threeForTonight: ThreeForTonightCoordinator(
                viewerProfileRepository: repositories.viewerProfile,
                viewerMovieStateRepository: repositories.viewerState,
                releaseWindowRepository: repositories.releaseWindow,
                decisionSetRepository: repositories.decisionSet,
                inputAssembler: inputAssembler,
                movieRepository: repositories.movie,
                availabilityRepository: repositories.availability,
                signer: StableDecisionCycleSigner(),
                diagnosticsSink: RecordPilotSearch(repository: viewingDecisions)
            ),
            manageViewerProfile: ManageViewerProfile(
                repository: repositories.viewerProfile,
                catalog: .spainHouseholdV1
            ),
            getCalibrationMovieMetadata: GetCalibrationMovieMetadata(
                repository: repositories.calibrationMovieMetadata
            ),
            getViewerStateRecoveryNotice: GetViewerStateRecoveryNotice(
                repository: ViewerStateRecoveryNoticeAdapter(
                    repository: repositories.viewerState
                )
            ),
            resetUnrecoverableViewerState: ResetUnrecoverableViewerState(
                repository: ViewerStateDestructiveRecoveryAdapter(
                    repository: repositories.viewerState
                )
            ),
            resolveCalibrationCatalog: ResolveCalibrationCatalog(
                repository: repositories.calibrationCatalog
            )
        )
    }
}

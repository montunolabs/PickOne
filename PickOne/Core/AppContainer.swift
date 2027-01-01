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
    let movieMarksModel: MovieMarksModel
    let recommendationViewModel: RecommendationViewModel
    let homeDecisionViewModel: HomeDecisionViewModel
    let viewerProfileViewModel: ViewerProfileViewModel
    let streamingServicesViewModel: StreamingServicesViewModel
    let storeCountryModel = StoreCountryModel(repository: makeStoreCountryRepository())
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
            homeViewerMovieStateUpdateUseCase = UITestingHomeFeedbackUpdate(
                base: useCases.updateViewerMovieState,
                failsFirstUpdate: AppConfiguration.failsFirstHomeFeedbackForUITests
            )
        } else {
            movieDetailUseCase = useCases.getMovieDetail
            availabilityUseCase = useCases.checkMovieAvailability
            playbackOptionsUseCase = useCases.preparePlaybackOptions
            homeUseCase = useCases.threeForTonight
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
            useCases: useCases, homeUseCase: homeUseCase, viewingDecisions: viewingDecisions,
            tonightMood: repositories.tonightMood
        )
        self.homeDecisionViewModel = homeDecisionViewModel
        watchlistViewModel = WatchlistViewModel(
            getWatchlist: useCases.getWatchlist,
            setMembership: useCases.setWatchlistMembership,
            eligibilityDidChange: { [weak homeDecisionViewModel] change in
                homeDecisionViewModel?.repair(after: change)
            }
        )
        movieMarksModel = MovieMarksModel(
            getViewerMovieStates: useCases.getViewerMovieStates,
            updateViewerMovieState: useCases.updateViewerMovieState
        )
        searchViewModel = SearchViewModel(searchMovies: searchMovies, searchHistory: useCases.searchHistory)
        recommendationViewModel = RecommendationViewModel(getChatRecommendations: useCases.getChatRecommendations)
        viewerProfileViewModel = Self.makeViewerProfileModel(useCases: useCases)
        streamingServicesViewModel = StreamingServicesViewModel(getCatalog: useCases.getStreamingServiceCatalog)
        let myMovies = MyMoviesViewModel(
            getMyMovies: useCases.getMyMovies,
            getMovieMetadata: AppConfiguration.isUITesting ? nil : useCases.getCalibrationMovieMetadata
        )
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
        if AppConfiguration.usesHomePosterScenarioForUITests {
            UITestingHomeArtwork.primePoster(in: imageCache)
        }
        return ImagePipeline(cache: imageCache)
    }

    /// Each UI journey starts without a mood.
    static func makeTonightMoodRepository() -> UserDefaultsTonightMoodRepository {
        guard AppConfiguration.isUITesting else { return UserDefaultsTonightMoodRepository() }
        let suiteName = "PickOne.UITesting.TonightMood"
        UserDefaults(suiteName: suiteName)?.removePersistentDomain(forName: suiteName)
        return UserDefaultsTonightMoodRepository(suiteName: suiteName)
    }

    static func makeHomeDecisionModel(
        useCases: UseCases,
        homeUseCase: any ThreeForTonightUseCase,
        viewingDecisions: any ViewingDecisionRepository,
        tonightMood: any TonightMoodRepository
    ) -> HomeDecisionViewModel {
        HomeDecisionViewModel(
            threeForTonight: homeUseCase,
            // UI journeys use fixture movie IDs. Hydrating them from live TMDB
            // replaces fixture titles with real ones and makes the tests
            // depend on the network.
            getMovieDisplayMetadata: AppConfiguration.isUITesting
                ? nil : useCases.getMovieDisplayMetadata,
            moodRepository: tonightMood,
            pickModel: HomePickViewModel(
                manage: ManageViewingDecision(repository: viewingDecisions)
            )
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
        let tonightMood: UserDefaultsTonightMoodRepository
        let recommendation: StubRecommendationRepository
        let movieTheme: any MovieThemeRepository
        let decisionCandidate: DefaultDecisionCandidateRepository
        let decisionSet: DefaultDecisionSetRepository
        let calibrationCatalog: DefaultCalibrationCatalogRepository
        let streamingServiceCatalog: any StreamingServiceCatalogRepository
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
        let getViewerMovieStates: GetViewerMovieStates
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
        let getStreamingServiceCatalog: GetStreamingServiceCatalog
    }

    static func makeDiscoveryFeed(useCases: UseCases) -> any GetDiscoveryFeedUseCase {
        AppConfiguration.isUITesting ? UITestingDiscoveryFeedUseCase() : useCases.getDiscoveryFeed
    }

    static func makeSearchMovies(useCases: UseCases) -> any SearchMoviesUseCase {
        AppConfiguration.isUITesting ? UITestingSearchMoviesUseCase() : useCases.searchMovies
    }

    /// UI journeys always start in Spain, whatever the simulator's account.
    static func makeStoreCountryRepository() -> (any StoreCountryRepository)? {
        AppConfiguration.isUITesting ? nil : AppStoreCountryRepository()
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
        // The published app has no screen to read or delete measurement, so it records none.
        #if DEBUG
            let recordsMeasurement = true
        #else
            let recordsMeasurement = false
        #endif
        return LocalViewingDecisionRepository(store: store, recordsMeasurement: recordsMeasurement)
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
                    apiKey: AppConfiguration.tmdbAPIKey,
                    contentLocale: MovieContentLocale(effectiveLocale: .current)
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
            tonightMood: makeTonightMoodRepository(),
            recommendation: StubRecommendationRepository(),
            movieTheme: makeMovieThemeRepository(httpClient: httpClient),
            decisionCandidate: DefaultDecisionCandidateRepository(
                client: TMDBDecisionCandidateClient(
                    httpClient: httpClient,
                    apiKey: AppConfiguration.tmdbAPIKey,
                    contentLocale: MovieContentLocale(effectiveLocale: .current)
                )
            ),
            decisionSet: DefaultDecisionSetRepository(
                store: UserDefaultsDecisionSetDataStore()
            ),
            calibrationCatalog: makeCalibrationCatalogRepository(httpClient: httpClient, viewerState: viewerState),
            streamingServiceCatalog: makeStreamingServiceCatalogRepository(httpClient: httpClient),
            availabilityClock: availabilityClock
        )
    }

    static func makeMovieThemeRepository(httpClient: any HTTPClient) -> any MovieThemeRepository {
        DefaultMovieThemeRepository(
            client: TMDBMovieKeywordClient(
                httpClient: httpClient,
                apiKey: AppConfiguration.tmdbAPIKey
            ),
            cacheStore: MemoryCacheStore(),
            ttl: AppConfiguration.movieDetailCacheTTL
        )
    }

    static func makeStreamingServiceCatalogRepository(
        httpClient: any HTTPClient
    ) -> any StreamingServiceCatalogRepository {
        guard !AppConfiguration.isUITesting else {
            return UITestingStreamingServiceCatalog()
        }
        return DefaultStreamingServiceCatalogRepository(
            remote: TMDBStreamingServiceClient(
                httpClient: httpClient,
                apiKey: AppConfiguration.tmdbAPIKey
            ),
            cache: (try? CachesStreamingServiceStore()) ?? UnavailableStreamingServiceCacheStore()
        )
    }

    static func makeCalibrationCatalogRepository(
        httpClient: any HTTPClient,
        viewerState: any ViewerMovieStateRepository
    ) -> DefaultCalibrationCatalogRepository {
        let remote: any CalibrationCatalogRemoteSource
        let cache: any CalibrationCatalogCacheStore
        if AppConfiguration.isUITesting {
            remote = UnavailableCatalogRemoteSource()
            cache = UnavailableCalibrationCatalogCacheStore()
        } else {
            remote = TMDBCalibrationCatalogSource(
                client: TMDBCalibrationDiscoveryClient(
                    httpClient: httpClient,
                    apiKey: AppConfiguration.tmdbAPIKey
                ),
                ratedMovieIDs: {
                    let states = await (try? viewerState.snapshot().states) ?? []
                    return Set(states.filter { $0.reaction != nil }.map(\.movieID))
                }
            )
            cache = (try? CachesCalibrationCatalogStore()) ?? UnavailableCalibrationCatalogCacheStore()
        }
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
                availabilityRepository: repositories.availability,
                themeRepository: repositories.movieTheme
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
            availabilityRepository: repositories.availability,
            themeRepository: repositories.movieTheme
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
            getViewerMovieStates: GetViewerMovieStates(repository: repositories.viewerState),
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
                tonightMoodRepository: repositories.tonightMood,
                decisionSetRepository: repositories.decisionSet,
                inputAssembler: inputAssembler,
                movieRepository: repositories.movie,
                availabilityRepository: repositories.availability,
                signer: StableDecisionCycleSigner(),
                diagnosticsSink: RecordPilotSearch(repository: viewingDecisions)
            ),
            manageViewerProfile: ManageViewerProfile(
                repository: repositories.viewerProfile,
                catalog: .spainHouseholdV1,
                suggestedRegion: AppConfiguration.isUITesting ? .spain : .suggested(for: .current),
                storeCountry: makeStoreCountryRepository()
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
            ),
            getStreamingServiceCatalog: GetStreamingServiceCatalog(
                catalogRepository: repositories.streamingServiceCatalog,
                profileRepository: repositories.viewerProfile
            )
        )
    }
}

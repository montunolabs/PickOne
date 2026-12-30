import Foundation
import Observation

@MainActor
@Observable
final class StreamingServicesViewModel {
    enum State: Equatable {
        case loading
        case loaded(StreamingServiceCatalog)
        case failed
    }

    private let getCatalog: any GetStreamingServiceCatalogUseCase
    private(set) var state: State = .loading

    init(getCatalog: any GetStreamingServiceCatalogUseCase) {
        self.getCatalog = getCatalog
    }

    private var shownRegion: ViewingRegion? {
        guard case let .loaded(catalog) = state else { return nil }
        return catalog.region
    }

    /// Keeps the current list on screen while it is refreshed, unless it belongs
    /// to another region.
    func load(region: ViewingRegion) async {
        if shownRegion != region {
            state = .loading
        }
        do {
            let catalog = try await getCatalog.execute(region: region)
            guard !Task.isCancelled else { return }
            state = .loaded(catalog)
        } catch {
            guard !Task.isCancelled else { return }
            guard case .loaded = state else {
                state = .failed
                return
            }
        }
    }

    static func matches(
        _ query: String,
        in services: [StreamingService]
    ) -> [StreamingService] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return services }
        return services.filter {
            $0.displayName.localizedStandardContains(query)
                || $0.name.localizedStandardContains(query)
        }
    }
}

extension ViewingRegion {
    /// Every supported country whose name contains the query, by name.
    static func matches(_ query: String) -> [ViewingRegion] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return supported
            .filter { query.isEmpty || $0.localizedName.localizedStandardContains(query) }
            .sorted { $0.localizedName.localizedStandardCompare($1.localizedName) == .orderedAscending }
    }

    /// The country's name in the app's language.
    var localizedName: String {
        Locale.current.localizedString(forRegionCode: code) ?? code
    }
}

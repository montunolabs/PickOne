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

    /// Keeps the current list on screen while it is refreshed.
    func load() async {
        if state == .failed {
            state = .loading
        }
        do {
            state = try await .loaded(getCatalog.execute())
        } catch is CancellationError {
            return
        } catch {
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
    /// The country's name in the app's language.
    var localizedName: String {
        Locale.current.localizedString(forRegionCode: code) ?? code
    }
}

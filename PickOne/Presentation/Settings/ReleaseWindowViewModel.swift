import Observation

@MainActor
@Observable
final class ReleaseWindowViewModel {
    private let repository: any ReleaseWindowRepository
    private(set) var selection: ReleaseWindow

    init(repository: any ReleaseWindowRepository) {
        self.repository = repository
        selection = repository.releaseWindow()
    }

    func select(_ releaseWindow: ReleaseWindow) {
        guard releaseWindow != selection else { return }
        repository.save(releaseWindow)
        selection = releaseWindow
    }
}

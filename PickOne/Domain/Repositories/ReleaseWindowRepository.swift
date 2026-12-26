protocol ReleaseWindowRepository: Sendable {
    func releaseWindow() -> ReleaseWindow
    func save(_ releaseWindow: ReleaseWindow)
}

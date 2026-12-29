import Observation

/// What the entry scene shows, from three unlit doors to the app name.
enum LaunchIntroStep: Int, Comparable {
    case doorsUnlit
    case doorLit
    case lightOnFloor
    case nameShown

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Plays the entry scene once per process. The app loads behind it, so it adds
/// no waiting beyond its own second.
@MainActor
@Observable
final class LaunchIntroModel {
    typealias Sleep = @MainActor (Duration) async throws -> Void

    private(set) var step = LaunchIntroStep.doorsUnlit
    private(set) var isFinished: Bool

    @ObservationIgnored private let sleep: Sleep
    @ObservationIgnored private var playback: Task<Void, Never>?

    init(
        isEnabled: Bool = true,
        sleep: @escaping Sleep = { try await Task.sleep(for: $0) }
    ) {
        isFinished = !isEnabled
        self.sleep = sleep
    }

    /// Starts the scene the first time only. SwiftUI may recreate the view while
    /// the app launches, so the scene must not depend on the view's lifetime.
    @discardableResult
    func start(reduceMotion: Bool, isVoiceOverRunning: Bool) -> Task<Void, Never> {
        if let playback { return playback }
        let playback = Task {
            await play(reduceMotion: reduceMotion, isVoiceOverRunning: isVoiceOverRunning)
        }
        self.playback = playback
        return playback
    }

    /// VoiceOver users go straight to the app, because the scene is only visual.
    private func play(reduceMotion: Bool, isVoiceOverRunning: Bool) async {
        defer { isFinished = true }
        guard !isVoiceOverRunning else { return }

        let steps: [(delay: Duration, step: LaunchIntroStep)] = reduceMotion
            ? [(.zero, .nameShown)]
            : [
                (.milliseconds(150), .doorLit),
                (.milliseconds(150), .lightOnFloor),
                (.milliseconds(250), .nameShown),
            ]
        do {
            for next in steps {
                try await sleep(next.delay)
                guard !isFinished else { return }
                step = next.step
            }
            try await sleep(.milliseconds(600))
        } catch {
            // An interrupted scene must never leave the app covered.
        }
    }

    func skip() {
        isFinished = true
    }
}

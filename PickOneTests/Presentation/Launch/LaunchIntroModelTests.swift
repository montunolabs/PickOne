@testable import PickOne
import Testing

@MainActor
@Suite("Launch intro")
struct LaunchIntroModelTests {
    @Test("the door lights up, the light falls, and then the name appears")
    func playsEveryStepInOrder() async {
        let clock = SleepRecorder()
        let model = LaunchIntroModel(sleep: clock.sleep)
        clock.onSleep = { clock.seenSteps.append(model.step) }

        await model.start(reduceMotion: false, isVoiceOverRunning: false).value

        #expect(clock.seenSteps == [.doorsUnlit, .doorLit, .lightOnFloor, .nameShown])
        #expect(model.isFinished)
    }

    @Test("the scene lasts little more than a second", arguments: [true, false])
    func staysShort(reduceMotion: Bool) async {
        let clock = SleepRecorder()
        let model = LaunchIntroModel(sleep: clock.sleep)

        await model.start(reduceMotion: reduceMotion, isVoiceOverRunning: false).value

        #expect(clock.total <= .milliseconds(1200))
    }

    @Test("with Reduce Motion the final scene appears at once")
    func reduceMotionShowsTheFinalScene() async {
        let clock = SleepRecorder()
        let model = LaunchIntroModel(sleep: clock.sleep)
        clock.onSleep = { clock.seenSteps.append(model.step) }

        await model.start(reduceMotion: true, isVoiceOverRunning: false).value

        #expect(clock.seenSteps == [.doorsUnlit, .nameShown])
        #expect(clock.total == .milliseconds(600))
        #expect(model.isFinished)
    }

    @Test("VoiceOver goes straight to the app")
    func voiceOverSkipsTheScene() async {
        let clock = SleepRecorder()
        let model = LaunchIntroModel(sleep: clock.sleep)

        await model.start(reduceMotion: false, isVoiceOverRunning: true).value

        #expect(clock.total == .zero)
        #expect(model.isFinished)
    }

    @Test("a tap uncovers the app and stops the scene")
    func skipStopsTheScene() async {
        let clock = SleepRecorder()
        let model = LaunchIntroModel(sleep: clock.sleep)
        clock.onSleep = { model.skip() }

        await model.start(reduceMotion: false, isVoiceOverRunning: false).value

        #expect(model.isFinished)
        #expect(model.step == .doorsUnlit)
    }

    @Test("a view that appears again does not restart or cut the scene")
    func repeatedStartPlaysOnce() async {
        let clock = SleepRecorder()
        let model = LaunchIntroModel(sleep: clock.sleep)
        clock.onSleep = { clock.seenSteps.append(model.step) }

        let first = model.start(reduceMotion: false, isVoiceOverRunning: false)
        let second = model.start(reduceMotion: false, isVoiceOverRunning: false)
        await first.value
        await second.value

        #expect(clock.seenSteps == [.doorsUnlit, .doorLit, .lightOnFloor, .nameShown])
    }

    @Test("an interrupted scene never leaves the app covered")
    func interruptionUncoversTheApp() async {
        let model = LaunchIntroModel(sleep: { _ in throw CancellationError() })

        await model.start(reduceMotion: false, isVoiceOverRunning: false).value

        #expect(model.isFinished)
    }

    @Test("a disabled scene never covers the app")
    func disabledSceneStartsFinished() {
        #expect(LaunchIntroModel(isEnabled: false).isFinished)
        #expect(!LaunchIntroModel().isFinished)
    }
}

@MainActor
private final class SleepRecorder {
    private(set) var total = Duration.zero
    var seenSteps: [LaunchIntroStep] = []
    var onSleep: () -> Void = {}

    func sleep(_ duration: Duration) async throws {
        total += duration
        onSleep()
    }
}

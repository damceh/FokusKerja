import Foundation
@testable import FokusKerja

/// An observer that watches nothing and an `AgentSettings` over throwaway defaults, for tests
/// that only need the objects to exist.
@MainActor
struct IdleAgents {
    let observer: AgentObserver
    let settings: AgentSettings
    let nudges = AgentNudgeModel()

    init(defaults: UserDefaults) {
        let nowhere = URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)")
        observer = AgentObserver(
            source: FileSystemSessionSource(root: { _ in nowhere }),
            hooks: StubHookEventSource(),
            monitorsContinuously: false
        )
        settings = AgentSettings(observer: observer, defaults: defaults)
    }
}

/// Manually advanced wall clock injected into `TimerEngine` and `DailyStore`.
final class FakeClock {
    var now: Date
    init(_ now: Date = .now) { self.now = now }
}

/// Records feedback events instead of playing sounds or posting notifications.
@MainActor
final class RecordingFeedback: FeedbackService {
    private(set) var events: [FeedbackEvent] = []
    override func prepare() {}
    override func send(_ event: FeedbackEvent) { events.append(event) }
    func reset() { events.removeAll() }
}

/// A throwaway `UserDefaults` domain, removed by `cleanUp()`.
struct ScratchDefaults {
    let defaults: UserDefaults
    private let suiteName = "fokuskerja.tests.\(UUID().uuidString)"

    init() {
        defaults = UserDefaults(suiteName: suiteName)!
    }

    func cleanUp() {
        defaults.removePersistentDomain(forName: suiteName)
    }
}

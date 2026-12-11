import Foundation
@testable import FokusKerja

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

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
    /// How many times the engine asked to prepare, which is when the permission prompt may show.
    private(set) var prepareCalls = 0
    override func prepare() { prepareCalls += 1 }
    override func send(_ event: FeedbackEvent) { events.append(event) }
    func reset() { events.removeAll() }
}

/// A throwaway `UserDefaults` domain, removed by `cleanUp()`.
///
/// The domain is an absolute path inside the temporary directory, which `UserDefaults` accepts as
/// a suite name and stores as a plist there. A named suite would instead leave an empty
/// `~/Library/Preferences/<suite>.plist` behind for every test: cfprefsd writes that file
/// asynchronously, so deleting it afterwards races and cannot be relied on.
struct ScratchDefaults {
    let defaults: UserDefaults
    /// The suite name, an absolute path in the temporary directory.
    let suitePath: String

    init() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "fokuskerja-tests", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        suitePath = directory.appending(path: UUID().uuidString).path(percentEncoded: false)
        defaults = UserDefaults(suiteName: suitePath)!
    }

    func cleanUp() {
        defaults.removePersistentDomain(forName: suitePath)
        // Best effort: cfprefsd may still write the file after this. That only leaves a stray
        // file in the temporary directory, which the OS clears; Preferences stays untouched.
        try? FileManager.default.removeItem(atPath: suitePath + ".plist")
    }
}

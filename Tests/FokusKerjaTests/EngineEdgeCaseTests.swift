import XCTest
@testable import FokusKerja

private final class FakeClock {
    var now: Date
    init(_ now: Date) { self.now = now }
}

@MainActor
private final class RecordingFeedback: FeedbackService {
    private(set) var events: [FeedbackEvent] = []
    override func prepare() {}
    override func send(_ event: FeedbackEvent) { events.append(event) }
}

@MainActor
final class OvertimeScopeTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() async throws {
        suiteName = "fokuskerja.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func makeEngine(clock: FakeClock, feedback: RecordingFeedback) -> TimerEngine {
        var seeded = GamificationState(lastActiveDate: clock.now)
        seeded.totalXP = 100
        let store = DailyStore(defaults: defaults, now: { clock.now })
        try? store.save(PersistedState(session: SessionState(), gamification: seeded))
        return TimerEngine(store: store, feedback: feedback, clock: { clock.now })
    }

    func testShortBreakEndsAtZeroWithoutOvertimeOrDrain() async throws {
        let clock = FakeClock(.now)
        let feedback = RecordingFeedback()
        let engine = makeEngine(clock: clock, feedback: feedback)

        engine.switchMode(to: .shortBreak)
        engine.start()
        clock.now.addTimeInterval(TimeInterval(TimerMode.shortBreak.defaultDuration + 9))
        try await Task.sleep(for: .milliseconds(700))

        XCTAssertFalse(engine.isRunning)
        XCTAssertFalse(engine.isOvertime)
        XCTAssertTrue(engine.gamification.isCleanDay)
        XCTAssertEqual(engine.gamification.totalXP, 100)
        XCTAssertEqual(feedback.events.count, 1)
        guard case .breakCompleted(.shortBreak)? = feedback.events.first else {
            return XCTFail("expected breakCompleted(.shortBreak), got \(feedback.events)")
        }
    }

    func testCoffeeStillEntersOvertimeAndDrainsXP() async throws {
        let clock = FakeClock(.now)
        let feedback = RecordingFeedback()
        let engine = makeEngine(clock: clock, feedback: feedback)

        engine.switchMode(to: .coffee)
        engine.start()
        clock.now.addTimeInterval(TimeInterval(TimerMode.coffee.defaultDuration + 9))
        try await Task.sleep(for: .milliseconds(700))

        XCTAssertTrue(engine.isOvertime)
        XCTAssertFalse(engine.gamification.isCleanDay)
        XCTAssertEqual(engine.gamification.totalXP, 98)
        guard case .overtimeStarted(.coffee)? = feedback.events.first else {
            return XCTFail("expected overtimeStarted(.coffee), got \(feedback.events)")
        }
    }
}

final class StreakRolloverTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func loadStreak(lastGoalDaysAgo: Int, streak: Int) -> Int {
        let today = calendar.date(from: DateComponents(year: 2026, month: 6, day: 10, hour: 9))!
        let lastGoal = calendar.date(byAdding: .day, value: -lastGoalDaysAgo, to: today)!

        let suite = "fokuskerja.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        var gamification = GamificationState(lastActiveDate: lastGoal)
        gamification.streakDays = streak
        gamification.lastStreakAwardDate = lastGoal
        let store = DailyStore(defaults: defaults, calendar: calendar, now: { today })
        try? store.save(PersistedState(session: SessionState(), gamification: gamification))
        return store.load().gamification.streakDays
    }

    func testStreakResetsAfterAMissedCalendarDay() {
        XCTAssertEqual(loadStreak(lastGoalDaysAgo: 2, streak: 7), 0)
        XCTAssertEqual(loadStreak(lastGoalDaysAgo: 5, streak: 3), 0)
    }

    func testStreakSurvivesWhenGoalWasReachedYesterday() {
        XCTAssertEqual(loadStreak(lastGoalDaysAgo: 1, streak: 7), 7)
    }
}

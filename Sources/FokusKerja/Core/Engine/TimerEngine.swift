import Foundation
import Observation
import os

/// Owns the active session and gamification state, drives the wall-clock ticker,
/// and persists to `DailyStore` on meaningful changes (not on every tick).
///
/// Behavior notes:
/// - Focus reaching `00:00` completes the session and goes idle.
/// - Coffee and Scrolling reaching `00:00` enter soft-friction overtime: count up,
///   `isCleanDay = false`, live `-15 XP/m` drain. Never auto-switches.
/// - Short Break reaching `00:00` just ends (idle) with completion feedback; no overtime.
/// - `pause()` is ignored during overtime. `reset()` and `switchMode(to:)` end the current
///   session; an unfinished focus session is scored by elapsed time (anti-farming rule).
@MainActor
@Observable
final class TimerEngine {
    static let tickInterval: TimeInterval = 0.25
    nonisolated static let defaultSnoozeMinutes = 5

    private(set) var session: SessionState
    private(set) var gamification: GamificationState
    /// Wall-clock time of the last tick/action; views read time-derived values through this.
    private(set) var now: Date
    /// XP just earned by a focus session; clears itself after 3 seconds.
    private(set) var recentXPDelta: Int?

    @ObservationIgnored private let store: DailyStore
    @ObservationIgnored private let feedback: FeedbackService
    @ObservationIgnored private let rules: GamificationEngine
    @ObservationIgnored private let clock: () -> Date
    @ObservationIgnored private let logger = Logger(subsystem: "com.fokuskerja.macos", category: "timer")
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var xpDeltaTask: Task<Void, Never>?
    @ObservationIgnored private var dayChangeObserver: NSObjectProtocol?

    init(
        store: DailyStore = DailyStore(),
        feedback: FeedbackService? = nil,
        rules: GamificationEngine = GamificationEngine(),
        clock: @escaping () -> Date = { .now }
    ) {
        let persisted = store.load()
        self.session = persisted.session
        self.gamification = persisted.gamification
        self.now = clock()
        self.store = store
        self.feedback = feedback ?? FeedbackService()
        self.rules = rules
        self.clock = clock

        dayChangeObserver = NotificationCenter.default.addObserver(
            forName: .NSCalendarDayChanged, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rolloverIfNeeded() }
        }

        if session.isRunning {
            if session.targetEndDate == nil {
                clearActive()
                refreshIdlePlan()
                persist()
            } else {
                startTicker()
                tick()
            }
        }
    }

    isolated deinit {
        if let dayChangeObserver { NotificationCenter.default.removeObserver(dayChangeObserver) }
        stopTicker()
        xpDeltaTask?.cancel()
    }

    // MARK: - Derived values for views

    var activeMode: TimerMode { session.activeMode }
    var isRunning: Bool { session.isRunning }
    var isOvertime: Bool { session.isOvertime }
    var isPaused: Bool { !session.isRunning && session.pausedRemainingSeconds != nil }
    var hasActiveSession: Bool { session.isRunning || session.pausedRemainingSeconds != nil }
    var overtimeSeconds: Int { session.overtimeSeconds }
    /// XP removed so far in the current overtime stretch (positive number).
    var currentOvertimeXPDrained: Int { session.overtimeXPDrained }

    var currentTask: String {
        get { session.currentTask }
        set { session.currentTask = newValue }
    }

    /// Countdown shown on the ring; `0` during overtime, full duration/pool when idle.
    var remainingSeconds: Int {
        if session.isOvertime { return 0 }
        if let remaining = preciseRemaining(at: now) { return Int(remaining.rounded(.up)) }
        return idleDurationSeconds
    }

    /// 0...1 elapsed fraction of the current session (1 during overtime).
    var progress: Double {
        if session.isOvertime { return 1 }
        let planned = session.plannedDurationSeconds
        guard planned > 0, hasActiveSession else { return 0 }
        return min(1, max(0, 1 - Double(remainingSeconds) / Double(planned)))
    }

    /// Daily focus total including the focus session currently in progress.
    var liveDailyFocusSeconds: Int { session.dailyFocusSeconds + focusElapsedSeconds(at: now) }

    // MARK: - Actions

    func start() {
        rolloverIfNeeded()
        guard !session.isRunning else { return }
        feedback.prepare()
        if session.pausedRemainingSeconds != nil {
            resume()
            return
        }

        let date = clock()
        now = date
        let planned = session.activeMode == .scrolling
            ? session.scrollingRemainingSeconds
            : session.duration(for: session.activeMode)
        session.plannedDurationSeconds = planned
        session.sessionStartDate = date
        session.targetEndDate = date.addingTimeInterval(Double(planned))
        session.pausedRemainingSeconds = nil
        session.isRunning = true
        resetOvertimeFields()
        session.isSnoozed = false
        startTicker()
        tick()
        persist()
    }

    func pause() {
        guard session.isRunning, !session.isOvertime, let end = session.targetEndDate else { return }
        let date = clock()
        now = date
        syncScrollingPool(at: date)
        session.pausedRemainingSeconds = max(0, end.timeIntervalSince(date))
        session.targetEndDate = nil
        session.isRunning = false
        stopTicker()
        persist()
    }

    func resume() {
        guard !session.isRunning, let paused = session.pausedRemainingSeconds else { return }
        let date = clock()
        now = date
        session.targetEndDate = date.addingTimeInterval(paused)
        session.pausedRemainingSeconds = nil
        session.isRunning = true
        startTicker()
        persist()
    }

    /// Stops the current session and returns to idle in the same mode.
    func reset() {
        endCurrentSession(at: clock())
        refreshIdlePlan()
        persist()
    }

    /// Ends the current session (scoring an unfinished focus session) and selects `mode`, idle.
    func switchMode(to mode: TimerMode) {
        rolloverIfNeeded()
        guard mode != session.activeMode else { return }
        endCurrentSession(at: clock())
        session.activeMode = mode
        refreshIdlePlan()
        persist()
    }

    /// Ends overtime and grants `minutes` more of the same mode. Today's clean bonus stays voided.
    func snoozeOvertime(minutes: Int = TimerEngine.defaultSnoozeMinutes) {
        guard session.isOvertime, minutes > 0 else { return }
        let date = clock()
        now = date
        let seconds = minutes * 60
        session.plannedDurationSeconds = seconds
        session.sessionStartDate = date
        session.targetEndDate = date.addingTimeInterval(Double(seconds))
        session.isSnoozed = true
        resetOvertimeFields()
        persist()
    }

    /// Leaves any break/allowance session and starts a fresh focus session.
    func returnToFocus() {
        if session.activeMode != .focus { switchMode(to: .focus) }
        start()
    }

    // MARK: - Settings

    /// Duration/allowance edits are blocked for the mode that is currently in a session.
    func canEditQuota(for mode: TimerMode) -> Bool {
        !(hasActiveSession && session.activeMode == mode)
    }

    func setDuration(_ seconds: Int, for mode: TimerMode) {
        guard mode != .scrolling, canEditQuota(for: mode) else { return }
        let value = max(60, seconds)
        switch mode {
        case .focus: session.focusDurationSeconds = value
        case .shortBreak: session.shortBreakDurationSeconds = value
        case .coffee: session.coffeeDurationSeconds = value
        case .scrolling: return
        }
        refreshIdlePlan()
        persist()
    }

    /// Changes the daily scrolling allowance; today's remaining pool shifts by the same amount.
    func setScrollingAllowance(_ seconds: Int) {
        guard canEditQuota(for: .scrolling) else { return }
        let value = max(0, seconds)
        let shifted = session.scrollingRemainingSeconds + value - session.scrollingAllowanceSeconds
        session.scrollingRemainingSeconds = min(value, max(0, shifted))
        session.scrollingAllowanceSeconds = value
        refreshIdlePlan()
        persist()
    }

    func setDailyFocusGoal(_ seconds: Int) {
        session.dailyFocusGoalSeconds = max(60, seconds)
        persist()
    }

    /// Saves the task text; called when editing ends rather than on every keystroke.
    func commitCurrentTask() {
        persist()
    }

    // MARK: - Ticking

    private func startTicker() {
        guard ticker == nil else { return }
        let timer = Timer(timeInterval: Self.tickInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        timer.tolerance = 0.05
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func stopTicker() {
        ticker?.invalidate()
        ticker = nil
    }

    /// One wall-clock evaluation. The ticker calls this; tests call it after advancing the injected clock.
    func tick() {
        guard session.isRunning, let end = session.targetEndDate else {
            stopTicker()
            return
        }
        let date = clock()
        now = date

        if session.activeMode == .focus {
            if date >= end { finishFocus(at: date, completed: true) }
            return
        }

        if !session.isOvertime {
            syncScrollingPool(at: date)
            if date >= end {
                guard session.activeMode.entersOvertime else {
                    finishBreak()
                    return
                }
                enterOvertime()
            }
        }
        if session.isOvertime { updateOvertime(at: date, end: end) }
    }

    // MARK: - Session lifecycle

    private func finishFocus(at date: Date, completed: Bool) {
        guard session.activeMode == .focus, hasActiveSession else { return }
        let planned = session.plannedDurationSeconds
        let elapsed = focusElapsedSeconds(at: date)
        clearActive()
        rolloverIfNeeded()

        if elapsed >= 60 { session.dailyFocusSeconds += elapsed }
        let xp = rules.awardFocusXP(elapsedSeconds: elapsed, plannedSeconds: planned, to: &gamification)
        rules.registerDailyGoal(for: session, in: &gamification, now: date)
        refreshIdlePlan()

        if xp > 0 { showXPDelta(xp) }
        if completed { feedback.send(.focusCompleted(xp: xp)) }
        persist()
    }

    private func finishBreak() {
        let mode = session.activeMode
        clearActive()
        refreshIdlePlan()
        feedback.send(.breakCompleted(mode))
        persist()
    }

    private func endCurrentSession(at date: Date) {
        if session.activeMode == .focus {
            finishFocus(at: date, completed: false)
        } else {
            syncScrollingPool(at: date)
            clearActive()
        }
    }

    private func clearActive() {
        stopTicker()
        session.isRunning = false
        session.sessionStartDate = nil
        session.targetEndDate = nil
        session.pausedRemainingSeconds = nil
        session.isSnoozed = false
        resetOvertimeFields()
    }

    private func resetOvertimeFields() {
        session.isOvertime = false
        session.overtimeSeconds = 0
        session.overtimeDrainUnits = 0
        session.overtimeXPDrained = 0
    }

    // MARK: - Overtime

    private func enterOvertime() {
        session.isOvertime = true
        session.overtimeSeconds = 0
        session.overtimeDrainUnits = 0
        session.overtimeXPDrained = 0
        rules.markOvertime(&gamification)
        feedback.send(.overtimeStarted(session.activeMode))
        persist()
    }

    private func updateOvertime(at date: Date, end: Date) {
        let seconds = max(0, Int(date.timeIntervalSince(end)))
        session.overtimeSeconds = seconds
        let due = rules.overtimeDrainXP(forOvertimeSeconds: seconds)
        guard due > session.overtimeDrainUnits else { return }
        let drained = rules.drainXP(due - session.overtimeDrainUnits, from: &gamification)
        session.overtimeDrainUnits = due
        session.overtimeXPDrained += drained
        persist()
    }

    // MARK: - Helpers

    /// Exact seconds left: from `targetEndDate` while running, the stored remainder while paused.
    private func preciseRemaining(at date: Date) -> Double? {
        if let end = session.targetEndDate { return max(0, end.timeIntervalSince(date)) }
        return session.pausedRemainingSeconds
    }

    private var idleDurationSeconds: Int {
        session.activeMode == .scrolling ? session.scrollingRemainingSeconds : session.plannedDurationSeconds
    }

    private func focusElapsedSeconds(at date: Date) -> Int {
        guard session.activeMode == .focus, hasActiveSession, let remaining = preciseRemaining(at: date) else { return 0 }
        let planned = session.plannedDurationSeconds
        return max(0, min(planned, Int((Double(planned) - remaining).rounded(.down))))
    }

    /// Writes the live scrolling pool from the wall clock (skipped during overtime and snooze).
    private func syncScrollingPool(at date: Date) {
        guard
            session.activeMode == .scrolling, session.isRunning, !session.isOvertime, !session.isSnoozed,
            let end = session.targetEndDate
        else { return }
        let remaining = max(0, Int(end.timeIntervalSince(date).rounded(.up)))
        if remaining != session.scrollingRemainingSeconds { session.scrollingRemainingSeconds = remaining }
    }

    private func refreshIdlePlan() {
        guard !hasActiveSession else { return }
        session.plannedDurationSeconds = session.activeMode == .scrolling
            ? session.scrollingRemainingSeconds
            : session.duration(for: session.activeMode)
    }

    private func rolloverIfNeeded() {
        guard !hasActiveSession else { return }
        let current = PersistedState(session: session, gamification: gamification)
        let reset = store.applyingDailyReset(current)
        guard reset != current else { return }
        session = reset.session
        gamification = reset.gamification
        refreshIdlePlan()
        persist()
    }

    private func showXPDelta(_ xp: Int) {
        recentXPDelta = xp
        xpDeltaTask?.cancel()
        xpDeltaTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            self?.recentXPDelta = nil
        }
    }

    private func persist() {
        do {
            try store.save(PersistedState(session: session, gamification: gamification))
        } catch {
            logger.error("Failed to persist state: \(error.localizedDescription)")
        }
    }
}

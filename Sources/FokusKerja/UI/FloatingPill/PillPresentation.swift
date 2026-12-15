import SwiftUI

/// What the pill shows for the engine's current state. Kept separate from the view so the
/// normal and overtime variants can be checked without rendering anything.
@MainActor
struct PillPresentation: Equatable {
    let timerText: String
    let subtitle: String
    let isOvertime: Bool
    let isPaused: Bool
    let accent: Color

    init(engine: TimerEngine) {
        let mode = engine.activeMode
        isOvertime = engine.isOvertime
        isPaused = engine.isPaused

        if engine.isOvertime {
            timerText = TimeFormat.overtime(engine.overtimeSeconds)
            subtitle = String(localized: "-\(GamificationEngine.overtimeDrainPerMinute) XP/m • Overtime")
            accent = Graphite.systemRed
        } else {
            timerText = TimeFormat.clock(engine.remainingSeconds)
            if let xp = engine.recentXPDelta {
                subtitle = "+\(xp) XP • \(mode.title)"
            } else {
                subtitle = "\(mode.title) • \(TimeFormat.multiplier(engine.gamification.cleanMultiplier))"
            }
            accent = mode.accentColor
        }
    }

    /// Status dot color: mode accent while running, red in overtime, muted otherwise.
    func dotColor(isRunning: Bool) -> Color {
        if isOvertime { return Graphite.systemRed }
        return isRunning ? accent : Graphite.textMuted
    }
}

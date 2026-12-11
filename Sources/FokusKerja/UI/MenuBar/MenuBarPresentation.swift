import Foundation

/// The menu bar item's glyph and countdown text for the engine's current state.
@MainActor
struct MenuBarPresentation: Equatable {
    let glyph: MenuBarGlyphState
    /// `24:18`, `+04:32`, or `nil` when no session exists.
    let title: String?
    let isPaused: Bool

    init(engine: TimerEngine) {
        isPaused = engine.isPaused

        if engine.isOvertime {
            glyph = .overtime
            title = TimeFormat.overtime(engine.overtimeSeconds)
        } else if engine.isPaused {
            glyph = .paused(progress: engine.progress)
            title = TimeFormat.clock(engine.remainingSeconds)
        } else if engine.hasActiveSession {
            glyph = .active(progress: engine.progress)
            title = TimeFormat.clock(engine.remainingSeconds)
        } else {
            glyph = .idle
            title = nil
        }
    }
}

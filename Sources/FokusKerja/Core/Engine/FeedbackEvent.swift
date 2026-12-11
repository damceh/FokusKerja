import Foundation

enum FeedbackEvent {
    case focusCompleted(xp: Int)
    case breakCompleted(TimerMode)
    case overtimeStarted(TimerMode)
}

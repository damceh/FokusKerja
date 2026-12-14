import Foundation

/// Connects Agent transitions to the user: when the policy says an Agent finished while the user
/// is scrolling or on a break, it plays the sound, posts the notification and triggers the hop.
///
/// It only reads the engine.
@MainActor
final class AgentNudger {
    private var policy = AgentNudgePolicy()
    private let engine: TimerEngine
    private let feedback: FeedbackService
    private let model: AgentNudgeModel
    private let clock: () -> Date

    init(engine: TimerEngine, feedback: FeedbackService, model: AgentNudgeModel, clock: @escaping () -> Date = { .now }) {
        self.engine = engine
        self.feedback = feedback
        self.model = model
        self.clock = clock
    }

    /// Meant to be the `AgentObserver`'s `onTransition`.
    func handle(kind: AgentKind, old: AgentState, new: AgentState) {
        let shouldNudge = policy.shouldNudge(
            kind: kind,
            old: old,
            new: new,
            mode: engine.activeMode,
            hasActiveSession: engine.hasActiveSession,
            now: clock()
        )
        guard shouldNudge else { return }
        feedback.send(.agentFinished(kind))
        model.recordNudge(for: kind)
    }
}

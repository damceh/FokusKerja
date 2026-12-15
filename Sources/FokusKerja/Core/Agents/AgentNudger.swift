import Foundation

/// Sends feedback and triggers the bot's hop without changing the timer or XP.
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
        guard let reason = policy.shouldNudge(
            kind: kind,
            old: old,
            new: new,
            mode: engine.activeMode,
            hasActiveSession: engine.hasActiveSession,
            now: clock()
        ) else { return }

        switch reason {
        case .finished: feedback.send(.agentFinished(kind))
        case .needsYou: feedback.send(.agentNeedsYou(kind))
        }
        model.recordNudge(for: kind)
    }
}

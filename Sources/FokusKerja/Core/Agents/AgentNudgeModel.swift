import Observation

/// Counts the Nudges each Agent has received. Bots use the count as the trigger of their hop,
/// so each Nudge plays it exactly once.
@MainActor
@Observable
final class AgentNudgeModel {
    private(set) var pulse: [AgentKind: Int] = [:]

    func recordNudge(for kind: AgentKind) {
        pulse[kind, default: 0] += 1
    }
}

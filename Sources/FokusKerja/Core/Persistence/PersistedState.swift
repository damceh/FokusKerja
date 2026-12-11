import Foundation

/// Everything persisted between launches.
struct PersistedState: Codable, Equatable, Sendable {
    var session: SessionState
    var gamification: GamificationState
}

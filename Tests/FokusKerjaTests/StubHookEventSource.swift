import Foundation
@testable import FokusKerja

final class StubHookEventSource: HookEventSource, @unchecked Sendable {
    let directory: URL? = nil
    private let lock = NSLock()
    private var current: [AgentHookEvent] = []
    private var requests: Set<AgentKind> = []
    private var cutoffs: [Date] = []

    var askedKinds: Set<AgentKind> { lock.withLock { requests } }
    var pruneDates: [Date] { lock.withLock { cutoffs } }

    func set(_ kind: AgentHookEvent.Kind, sessionID: String = "a", at time: Date) {
        lock.withLock { current = [AgentHookEvent(kind: kind, sessionID: sessionID, time: time)] }
    }

    func events(for kind: AgentKind) -> [AgentHookEvent] {
        lock.withLock {
            requests.insert(kind)
            return current
        }
    }

    func prune(olderThan cutoff: Date) {
        lock.withLock { cutoffs.append(cutoff) }
    }
}

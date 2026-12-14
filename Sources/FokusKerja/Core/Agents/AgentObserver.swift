import Foundation
import Observation

/// Watches the session files of the enabled Agents and publishes one `AgentState` per Agent.
///
/// Nothing is observed until an Agent is enabled. The first result after enabling an Agent is a
/// baseline: it sets the state without calling `onTransition`, so sessions that already exist
/// are never reported as news.
@MainActor
@Observable
final class AgentObserver {
    /// Safety net so sessions age out of the live window even when no file event arrives.
    static let pollInterval: TimeInterval = 30
    /// Coalescing window for bursts of writes (a streaming reply appends many entries). The
    /// first change after a quiet spell is not delayed by it.
    static let eventLatency: TimeInterval = 0.1
    /// Tail sizes tried in turn until a message is found; one message can be larger than a page.
    nonisolated private static let tailSizes = [64 * 1024, 256 * 1024, 1024 * 1024]

    private(set) var states: [AgentKind: AgentState] =
        Dictionary(uniqueKeysWithValues: AgentKind.allCases.map { ($0, AgentState.asleep) })
    private(set) var enabled: Set<AgentKind> = []

    /// Called when an Agent's state changes after its baseline. Never for the baseline itself.
    @ObservationIgnored var onTransition: (@MainActor (AgentKind, AgentState, AgentState) -> Void)?

    @ObservationIgnored private let source: SessionFileSource
    @ObservationIgnored private let clock: () -> Date
    @ObservationIgnored private let monitorsContinuously: Bool
    @ObservationIgnored private var baselined: Set<AgentKind> = []
    /// Bumped whenever `enabled` changes, so a scan that started under an older set of Agents
    /// is discarded instead of seeding a baseline with stale data.
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var eventStream: FileEventStream?
    @ObservationIgnored private var pollTimer: Timer?
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private var refreshQueued = false

    /// - Parameter monitorsContinuously: `false` skips the file events and the poll timer, so
    ///   tests drive `refresh()` themselves.
    init(source: SessionFileSource, clock: @escaping () -> Date = { .now }, monitorsContinuously: Bool = true) {
        self.source = source
        self.clock = clock
        self.monitorsContinuously = monitorsContinuously
    }

    isolated deinit {
        refreshTask?.cancel()
        stopMonitoring()
    }

    // MARK: Enabling

    func setEnabled(_ kind: AgentKind, _ isOn: Bool) {
        guard isOn != enabled.contains(kind) else { return }
        generation += 1
        baselined.remove(kind)
        if isOn {
            enabled.insert(kind)
        } else {
            enabled.remove(kind)
            states[kind] = .asleep
        }
        restartMonitoring()
        if isOn { requestRefresh() }
    }

    // MARK: Refreshing

    /// Scans the enabled Agents off the main actor, then publishes the result.
    func refresh() async {
        let kinds = enabled
        guard !kinds.isEmpty else { return }
        let source = source
        let now = clock()
        let startedAt = generation
        let results = await Task.detached(priority: .utility) {
            Self.scan(kinds: kinds, source: source, now: now)
        }.value
        // `setEnabled` queued a fresh scan for whatever changed meanwhile.
        guard startedAt == generation else { return }
        apply(results)
    }

    /// Fire-and-forget refresh that never runs two scans at once: a request made mid-scan runs
    /// one more scan afterwards.
    func requestRefresh() {
        guard refreshTask == nil else {
            refreshQueued = true
            return
        }
        refreshTask = Task { [weak self] in
            repeat {
                guard let self else { return }
                self.refreshQueued = false
                await self.refresh()
            } while self?.refreshQueued == true
            self?.refreshTask = nil
        }
    }

    private func apply(_ results: [AgentKind: AgentState]) {
        for (kind, new) in results where enabled.contains(kind) {
            let old = states[kind] ?? .asleep
            if old != new { states[kind] = new }
            if baselined.contains(kind) {
                if old != new { onTransition?(kind, old, new) }
            } else {
                baselined.insert(kind)
            }
        }
    }

    nonisolated private static func scan(
        kinds: Set<AgentKind>, source: SessionFileSource, now: Date
    ) -> [AgentKind: AgentState] {
        var results: [AgentKind: AgentState] = [:]
        let cutoff = now.addingTimeInterval(-AgentStateReducer.liveWindow)
        for kind in kinds {
            let snapshots = source.recentSessionFiles(for: kind, modifiedAfter: cutoff).map {
                AgentSessionSnapshot(
                    path: $0.url.path,
                    modified: $0.modified,
                    activity: activity(of: $0.url, kind: kind, source: source)
                )
            }
            results[kind] = AgentStateReducer.reduce(snapshots, now: now)
        }
        return results
    }

    nonisolated private static func activity(of url: URL, kind: AgentKind, source: SessionFileSource) -> AgentActivity? {
        for size in tailSizes {
            guard let (data, startedMidFile) = source.tail(of: url, maxBytes: size) else { return nil }
            if let activity = TailClassifier.classify(data, as: kind, startedMidFile: startedMidFile) {
                return activity
            }
            // The whole file was read; a bigger tail cannot show more.
            if !startedMidFile { return nil }
        }
        return nil
    }

    // MARK: Monitoring

    private func restartMonitoring() {
        stopMonitoring()
        guard monitorsContinuously, !enabled.isEmpty else { return }

        let paths = enabled.map(\.sessionRoot.path)
        eventStream = FileEventStream(paths: paths, latency: Self.eventLatency) { [weak self] in
            self?.requestRefresh()
        }
        pollTimer = Timer.scheduledTimer(withTimeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.requestRefresh() }
        }
    }

    private func stopMonitoring() {
        eventStream?.invalidate()
        eventStream = nil
        pollTimer?.invalidate()
        pollTimer = nil
    }
}

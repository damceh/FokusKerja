import Foundation
import Observation

/// Which Agents the user has turned Agent Bots on for. Off by default for every Agent: the
/// feature reads files owned by other tools, so it starts only when the user asks.
///
/// The choice is persisted, and every change is forwarded to the `AgentObserver`, which does
/// the observing.
@MainActor
@Observable
final class AgentSettings {
    static let defaultsKey = "com.fokuskerja.macos.agents.enabled.v1"

    private(set) var enabled: Set<AgentKind>

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let observer: AgentObserver

    /// Restores the saved choice and starts observing the Agents it names.
    init(observer: AgentObserver, defaults: UserDefaults = .standard) {
        let saved = defaults.stringArray(forKey: Self.defaultsKey) ?? []
        enabled = Set(saved.compactMap(AgentKind.init(rawValue:)))
        self.defaults = defaults
        self.observer = observer
        for kind in enabled { observer.setEnabled(kind, true) }
    }

    func setEnabled(_ kind: AgentKind, _ isOn: Bool) {
        guard isOn != enabled.contains(kind) else { return }
        if isOn { enabled.insert(kind) } else { enabled.remove(kind) }
        defaults.set(enabled.map(\.rawValue).sorted(), forKey: Self.defaultsKey)
        observer.setEnabled(kind, isOn)
    }
}

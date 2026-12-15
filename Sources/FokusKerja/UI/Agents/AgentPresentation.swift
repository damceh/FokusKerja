import Foundation

/// What an Agent's bot shows for its current state. Kept apart from the views so the mapping
/// can be checked without rendering anything.
struct AgentPresentation: Equatable {
    /// The state without its payload. Changing mood is what crossfades the bot; the two working
    /// frames inside one mood swap hard, like pixel art.
    enum Mood: Equatable {
        case asleep
        case working
        case waiting
        case needsYou
        case stopped
    }

    let kind: AgentKind
    let state: AgentState

    var name: String { kind.title }

    var mood: Mood {
        switch state {
        case .asleep: .asleep
        case .working: .working
        case .waiting: .waiting
        case .needsYou: .needsYou
        case .stopped: .stopped
        }
    }

    var isWorking: Bool { mood == .working }

    var stateText: String {
        switch state {
        case .asleep: String(localized: "Asleep")
        case .working(let sessions): sessions > 1 ? String(localized: "Working ×\(sessions)") : String(localized: "Working")
        case .waiting: String(localized: "Waiting for you")
        case .needsYou: String(localized: "Needs you")
        case .stopped: String(localized: "Stopped")
        }
    }

    var accessibilityLabel: String {
        switch state {
        case .asleep: String(localized: "\(name) is asleep")
        case .working(let sessions):
            sessions > 1 ? String(localized: "\(name) is working in \(sessions) sessions") : String(localized: "\(name) is working")
        case .waiting: String(localized: "\(name) is waiting for you")
        case .needsYou: String(localized: "\(name) needs you")
        case .stopped: String(localized: "\(name) stopped")
        }
    }

    /// - Parameter animates: `false` pins a working bot to its first frame (Reduce Motion, or no
    ///   loop running).
    func pose(frame: Int, animates: Bool) -> AgentBotPose {
        switch mood {
        case .asleep: .sleep
        case .working: animates && frame % 2 != 0 ? .workB : .workA
        case .waiting: .done
        case .needsYou: .needsYou
        case .stopped: .stopped
        }
    }

    /// The poses a working bot alternates between, one `SpringCurves.agentBotFrameInterval` each.
    static let workingPoses: [AgentBotPose] = [.workA, .workB]
}

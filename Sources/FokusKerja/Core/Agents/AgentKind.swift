import Foundation

/// A coding tool FokusKerja can observe.
enum AgentKind: String, CaseIterable, Codable, Sendable {
    case omp
    case claudeCode

    var title: String {
        switch self {
        case .omp: "omp"
        case .claudeCode: "Claude Code"
        }
    }

    var hookEventsDirectory: URL? {
        switch self {
        case .omp: nil
        case .claudeCode:
            FileManager.default.homeDirectoryForCurrentUser.appending(
                path: "Library/Application Support/FokusKerja/agent-events/claude", directoryHint: .isDirectory
            )
        }
    }

    /// Folder the tool writes one transcript file per session into, one level of project
    /// folders deep.
    var sessionRoot: URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        switch self {
        case .omp: return home.appending(path: ".omp/agent/sessions", directoryHint: .isDirectory)
        case .claudeCode: return home.appending(path: ".claude/projects", directoryHint: .isDirectory)
        }
    }
}

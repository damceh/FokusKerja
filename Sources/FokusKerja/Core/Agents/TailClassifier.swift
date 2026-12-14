import Foundation

/// Reads the end of a transcript file and reports only the kind of its last message.
///
/// The return type is an enum, so no transcript text can leave this function. Each line is
/// parsed inside this stack frame and dropped.
enum TailClassifier {
    /// - Parameters:
    ///   - tail: The last bytes of the file.
    ///   - startedMidFile: `true` when `tail` does not begin at the first byte of the file, in
    ///     which case its first line may be cut off and is ignored.
    /// - Returns: `nil` when no complete line in `tail` is a classifiable message.
    static func classify(_ tail: Data, as kind: AgentKind, startedMidFile: Bool) -> AgentActivity? {
        var lines = tail.split(separator: 0x0A, omittingEmptySubsequences: true)
        if startedMidFile, !lines.isEmpty { lines.removeFirst() }

        for line in lines.reversed() {
            guard let entry = try? JSONSerialization.jsonObject(with: Data(line)) as? [String: Any] else {
                continue
            }
            let activity = switch kind {
            case .omp: ompActivity(entry)
            case .claudeCode: claudeActivity(entry)
            }
            if let activity { return activity }
        }
        return nil
    }

    /// `nil` means "not a message entry": keep scanning backwards.
    private static func ompActivity(_ entry: [String: Any]) -> AgentActivity? {
        guard entry["type"] as? String == "message",
              let message = entry["message"] as? [String: Any],
              let role = message["role"] as? String else { return nil }

        switch role {
        case "assistant":
            switch message["stopReason"] as? String {
            case "stop": return .finished
            case "error", "aborted": return .stopped
            default: return .working
            }
        case "toolResult", "user":
            return .working
        default:
            return nil
        }
    }

    private static func claudeActivity(_ entry: [String: Any]) -> AgentActivity? {
        // Subagent traffic is interleaved in the same file and says nothing about the main turn.
        if entry["isSidechain"] as? Bool == true { return nil }

        switch entry["type"] as? String {
        case "assistant":
            let reason = (entry["message"] as? [String: Any])?["stop_reason"] as? String
            switch reason {
            case "end_turn", "stop_sequence": return .finished
            case "max_tokens", "refusal": return .stopped
            default: return .working
            }
        case "user":
            return isLocalCommand(entry) ? nil : .working
        default:
            return nil
        }
    }

    /// Built-in commands (`/clear`, `/model`, `/plugin`) log user entries that never reach the
    /// model. Commands that run a prompt, such as skills, are logged as `<command-message>` and
    /// still start a turn.
    private static func isLocalCommand(_ entry: [String: Any]) -> Bool {
        guard let content = (entry["message"] as? [String: Any])?["content"] as? String else { return false }
        return content.hasPrefix("<command-name>") || content.hasPrefix("<local-command-")
    }
}

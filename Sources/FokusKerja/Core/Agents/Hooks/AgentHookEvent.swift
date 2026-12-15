import Foundation

struct AgentHookEvent: Equatable, Sendable {
    enum Kind: String, CaseIterable, Sendable {
        case permissionRequest = "PermissionRequest"
        case elicitation = "Elicitation"
        case postToolUse = "PostToolUse"
        case postToolUseFailure = "PostToolUseFailure"
        case stop = "Stop"
        case userPromptSubmit = "UserPromptSubmit"
        case sessionEnd = "SessionEnd"

        var startsNeedsYou: Bool {
            switch self {
            case .permissionRequest, .elicitation: true
            case .postToolUse, .postToolUseFailure, .stop, .userPromptSubmit, .sessionEnd: false
            }
        }
    }

    let kind: Kind
    let sessionID: String
    let time: Date

    private struct Record: Decodable {
        let e: String
        let s: String
        let t: Int64
    }

    static func parse(_ data: Data) -> AgentHookEvent? {
        guard hasStrictTokens(data),
              let record = try? JSONDecoder().decode(Record.self, from: data),
              let kind = Kind(rawValue: record.e),
              isValidSessionID(record.s) else { return nil }

        return AgentHookEvent(kind: kind, sessionID: record.s, time: Date(timeIntervalSince1970: Double(record.t)))
    }

    static func isValidSessionID(_ id: String) -> Bool {
        (1...128).contains(id.utf8.count) && id.utf8.allSatisfy { byte in
            switch byte {
            case UInt8(ascii: "A")...UInt8(ascii: "Z"), UInt8(ascii: "a")...UInt8(ascii: "z"),
                 UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "_"), UInt8(ascii: "-"): true
            default: false
            }
        }
    }

    // Decoding alone can hide duplicate keys and coerce 1.0 or 1e0 to an integer.
    // None of the three required fields can contain a comma or an escaped quote.
    private static func hasStrictTokens(_ data: Data) -> Bool {
        var quoted = false
        var commas = 0
        for byte in data {
            switch byte {
            case UInt8(ascii: "\""): quoted.toggle()
            case UInt8(ascii: ","): commas += 1
            case UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "-"),
                 UInt8(ascii: "{"), UInt8(ascii: "}"), UInt8(ascii: ":"),
                 UInt8(ascii: " "), UInt8(ascii: "\t"), UInt8(ascii: "\n"), UInt8(ascii: "\r"):
                break
            default:
                if !quoted { return false }
            }
        }
        return commas == 2
    }
}

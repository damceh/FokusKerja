import Foundation

/// JSONSerialization validates values. This scanner keeps their UTF-8 ranges so edits never
/// re-encode a user's strings, numbers, whitespace or key order.
struct ClaudeSettingsScanner {
    typealias EditError = ClaudeSettingsEditor.EditError

    struct Member {
        let key: String
        let range: Range<Int>
        let value: Range<Int>
    }

    struct Event {
        let member: Member
        let elements: [Range<Int>]
        let groups: [Any]
    }

    let bytes: [UInt8]
    let object: [String: Any]
    let rootStart: Int
    let members: [Member]
    let hooks: Member?
    let events: [Event]

    init(_ text: String) throws {
        let data = Data(text.utf8)
        guard !data.starts(with: [0xEF, 0xBB, 0xBF]), !data.contains(0),
              let parsed = try? JSONSerialization.jsonObject(with: data) else { throw EditError.notValidJSON }
        guard let object = parsed as? [String: Any] else { throw EditError.unexpectedShape("root") }
        self.object = object
        let bytes = Array(data)
        self.bytes = bytes
        var cursor = Cursor(bytes: bytes)
        cursor.skipWhitespace()
        guard bytes[cursor.index] == 0x7B else { throw EditError.notValidJSON }
        rootStart = cursor.index
        let members = try cursor.members()
        self.members = members
        let hookFields = members.filter { $0.key == "hooks" }
        guard hookFields.count <= 1 else { throw EditError.unexpectedShape("duplicate hooks") }
        hooks = hookFields.first
        guard let hooks else {
            events = []
            return
        }
        guard let hookObject = object["hooks"] as? [String: Any] else { throw EditError.unexpectedShape("hooks") }
        cursor.index = hooks.value.lowerBound
        let fields = try cursor.members()
        var seen: Set<String> = []
        events = try fields.map { field in
            guard seen.insert(field.key).inserted, let groups = hookObject[field.key] as? [Any] else {
                throw EditError.unexpectedShape("hooks.\(field.key)")
            }
            cursor.index = field.value.lowerBound
            let elements = try cursor.elements()
            guard elements.count == groups.count else { throw EditError.notValidJSON }
            return Event(member: field, elements: elements, groups: groups)
        }
    }

    private struct Cursor {
        let bytes: [UInt8]
        var index = 0

        mutating func skipWhitespace() {
            while index < bytes.count, bytes[index] <= 0x20 { index += 1 }
        }

        mutating func members() throws -> [Member] {
            var result: [Member] = []
            index += 1
            skipWhitespace()
            if bytes[index] == 0x7D { return result }
            while true {
                let start = index
                skipString()
                guard let key = try? JSONDecoder().decode(String.self, from: Data(bytes[start..<index])) else {
                    throw EditError.notValidJSON
                }
                skipWhitespace()
                index += 1 // colon
                let range = try value()
                result.append(Member(key: key, range: start..<range.upperBound, value: range))
                skipWhitespace()
                if bytes[index] == 0x7D { return result }
                index += 1
                skipWhitespace()
                guard bytes[index] == 0x22 else { throw EditError.notValidJSON }
            }
        }

        mutating func elements() throws -> [Range<Int>] {
            var result: [Range<Int>] = []
            index += 1
            skipWhitespace()
            if bytes[index] == 0x5D { return result }
            while true {
                result.append(try value())
                skipWhitespace()
                if bytes[index] == 0x5D { return result }
                index += 1
                skipWhitespace()
                guard bytes[index] != 0x5D else { throw EditError.notValidJSON }
            }
        }

        // The input has already parsed. Only unquoted delimiters at this depth end a value.
        mutating func value() throws -> Range<Int> {
            skipWhitespace()
            let start = index
            var depth = 0
            while index < bytes.count {
                switch bytes[index] {
                case 0x22: skipString(); continue
                case 0x7B, 0x5B: depth += 1
                case 0x7D, 0x5D:
                    if depth == 0 { return start..<index }
                    // Foundation also accepts trailing commas, which are not valid JSON.
                    var previous = index - 1
                    while bytes[previous] <= 0x20 { previous -= 1 }
                    guard bytes[previous] != 0x2C else { throw EditError.notValidJSON }
                    depth -= 1
                case 0x2C, 0x20, 0x09, 0x0A, 0x0D:
                    if depth == 0 { return start..<index }
                default: break
                }
                index += 1
            }
            return start..<index
        }

        mutating func skipString() {
            index += 1
            while bytes[index] != 0x22 {
                index += bytes[index] == 0x5C ? 2 : 1
            }
            index += 1
        }
    }
}

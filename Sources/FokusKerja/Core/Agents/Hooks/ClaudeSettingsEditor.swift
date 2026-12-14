import Foundation

typealias ClaudeHookEvent = AgentHookEvent.Kind

enum ClaudeSettingsEditor {
    struct Installation: Equatable {
        let text: String
        let additions: [String]
    }

    enum EditError: Error, Equatable {
        case notValidJSON
        case unexpectedShape(String)
        case validationFailed(String)
    }

    static let command = #""$HOME/Library/Application Support/FokusKerja/claude-hook.sh" 2>/dev/null || true"#

    private typealias Document = ClaudeSettingsScanner
    private typealias Object = [String: Any]

    // Distinct JSON whitespace remembers which empty containers predated our entries.
    private enum Prefix: String {
        case standard = #"{"hooks":[{"type":"#
        case emptyArray = #"{"hooks": [{"type":"#
        case emptyHooks = #"{"hooks":[{ "type":"#
    }

    private static func isOurs(_ hook: Any) -> Bool {
        guard let command = (hook as? Object)?["command"] as? String else { return false }
        return command.contains(ClaudeHookScript.marker)
    }

    private static func containsHook(_ group: Any) -> Bool {
        guard let hooks = (group as? Object)?["hooks"] as? [Any] else { return false }
        return hooks.contains(where: isOurs)
    }

    static func isInstalled(in text: String) -> Bool {
        guard let document = try? Document(text) else { return false }
        return document.events.contains { $0.groups.contains(where: containsHook) }
    }

    static func installing(into text: String, command: String, events: [ClaudeHookEvent]) throws -> Installation {
        let document = try Document(text)
        let layout = Layout(document)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        let quoted = String(decoding: try encoder.encode(command), as: UTF8.self)
        let suffix = #""command","command":\#(quoted),"async":true}]}"#
        var changes: [Change] = []
        var missing: [String] = []
        var added: Set<String> = []
        for event in events {
            let name = event.rawValue
            if added.contains(name) { continue }
            if let existing = document.events.first(where: { $0.member.key == name }) {
                if existing.groups.contains(where: containsHook) { continue }
                let last = existing.elements.last
                let offset = last?.upperBound ?? (existing.member.value.lowerBound + 1)
                let prefix: Prefix = last == nil ? .emptyArray : .standard
                let block = (last == nil ? "" : ",") + layout.line(3) + prefix.rawValue + suffix
                changes.append(Change(range: offset..<offset, replacement: block))
            } else {
                missing.append(name)
            }
            added.insert(name)
        }
        guard !added.isEmpty else { return Installation(text: text, additions: []) }

        if !missing.isEmpty {
            let emptyHooks = document.hooks != nil && document.events.isEmpty
            let content = (emptyHooks ? Prefix.emptyHooks : .standard).rawValue + suffix
            let fields = missing.map { name in
                layout.line(2) + "\"\(name)\"" + layout.colon + "[" + layout.line(3) + content + layout.line(2) + "]"
            }.joined(separator: ",")
            if let hooks = document.hooks {
                let last = document.events.last?.member.range
                let offset = last?.upperBound ?? (hooks.value.lowerBound + 1)
                changes.append(Change(range: offset..<offset, replacement: (last == nil ? "" : ",") + fields))
            } else {
                let last = document.members.last?.range
                let offset = last?.upperBound ?? (document.rootStart + 1)
                let block = layout.line(1) + "\"hooks\"" + layout.colon + "{" + fields + layout.line(1) + "}"
                changes.append(Change(range: offset..<offset, replacement: (last == nil ? "" : ",") + block))
            }
        }

        changes.sort { $0.range.lowerBound < $1.range.lowerBound }
        let result = applying(changes, to: document)
        let installed = try validated(result)
        guard added.allSatisfy({ name in
            installed.events.first { $0.member.key == name }?.groups.contains(where: containsHook) == true
        }), try stripping(installed, only: added).text.utf8.elementsEqual(text.utf8) else {
            throw EditError.validationFailed("install round trip")
        }
        return Installation(text: result, additions: changes.map(\.replacement))
    }

    static func removing(from text: String) throws -> String {
        try stripping(Document(text), only: nil).text
    }

    static func removalBlocks(in text: String) throws -> [String] {
        let document = try Document(text)
        return try stripping(document, only: nil).changes.map {
            String(decoding: document.bytes[$0.range], as: UTF8.self)
        }
    }

    private static func stripping(_ document: Document, only names: Set<String>?) throws -> (text: String, changes: [Change]) {
        guard let hookIndex = document.members.firstIndex(where: { $0.key == "hooks" }),
              var expectedHooks = document.object["hooks"] as? Object else {
            return (String(decoding: document.bytes, as: UTF8.self), [])
        }
        var changes: [Change] = []
        var removedFields: Set<Int> = []
        var preserveHooks = false
        for (index, event) in document.events.enumerated() {
            let name = event.member.key
            if let names, !names.contains(name) { continue }
            var removed: Set<Int> = []
            var preserveArray = false
            for (i, group) in event.groups.enumerated() where containsHook(group) {
                guard let commands = (group as? Object)?["hooks"] as? [Any], commands.allSatisfy(isOurs) else {
                    throw EditError.unexpectedShape("mixed hook group in \(name)")
                }
                let bytes = document.bytes[event.elements[i]]
                if bytes.starts(with: Prefix.emptyArray.rawValue.utf8) { preserveArray = true }
                if bytes.starts(with: Prefix.emptyHooks.rawValue.utf8) { preserveHooks = true }
                removed.insert(i)
            }
            guard !removed.isEmpty else { continue }
            if removed.count == event.groups.count && !preserveArray {
                removedFields.insert(index)
                expectedHooks.removeValue(forKey: name)
            } else {
                expectedHooks[name] = event.groups.indices.filter { !removed.contains($0) }.map { event.groups[$0] }
                changes += deletions(removed, in: event.elements, after: event.member.value.lowerBound)
            }
        }

        var expected = document.object
        if !removedFields.isEmpty && expectedHooks.isEmpty && !preserveHooks {
            changes += deletions([hookIndex], in: document.members.map(\.range), after: document.rootStart)
            expected.removeValue(forKey: "hooks")
        } else {
            let opening = document.members[hookIndex].value.lowerBound
            changes += deletions(removedFields, in: document.events.map(\.member.range), after: opening)
            expected["hooks"] = expectedHooks
        }
        changes.sort { $0.range.lowerBound < $1.range.lowerBound }
        let result = applying(changes, to: document)
        let checked = try validated(result)
        guard NSDictionary(dictionary: expected).isEqual(checked.object) else {
            throw EditError.validationFailed("unrelated settings changed")
        }
        return (result, changes)
    }

    private static func validated(_ text: String) throws -> Document {
        do { return try Document(text) }
        catch { throw EditError.validationFailed("invalid edited JSON") }
    }

    /// Drop each consecutive run with its preceding separator, or its following one at the front.
    private static func deletions(_ removed: Set<Int>, in spans: [Range<Int>], after opening: Int) -> [Change] {
        var result: [Change] = []
        var index = 0
        while index < spans.count {
            guard removed.contains(index) else { index += 1; continue }
            let first = index
            repeat { index += 1 } while removed.contains(index)
            let range: Range<Int>
            if first > 0 {
                range = spans[first - 1].upperBound..<spans[index - 1].upperBound
            } else if index < spans.count {
                range = spans[first].lowerBound..<spans[index].lowerBound
            } else {
                range = (opening + 1)..<spans[index - 1].upperBound
            }
            result.append(Change(range: range, replacement: ""))
        }
        return result
    }

    private struct Change {
        let range: Range<Int>
        let replacement: String
    }

    private static func applying(_ changes: [Change], to document: Document) -> String {
        var output: [UInt8] = []
        output.reserveCapacity(document.bytes.count + changes.reduce(0) { $0 + $1.replacement.utf8.count })
        var cursor = 0
        for change in changes {
            output += document.bytes[cursor..<change.range.lowerBound]
            output += change.replacement.utf8
            cursor = change.range.upperBound
        }
        output += document.bytes[cursor...]
        return String(decoding: output, as: UTF8.self)
    }

    private struct Layout {
        let newline: String
        let indent: String
        var colon: String { newline.isEmpty ? ":" : ": " }

        init(_ document: Document) {
            let bytes = document.bytes
            let start = document.rootStart
            guard let end = bytes.lastIndex(of: 0x7D),
                  let lf = bytes[start..<end].firstIndex(of: 0x0A) else {
                newline = ""
                indent = "  "
                return
            }
            newline = bytes[lf - 1] == 0x0D ? "\r\n" : "\n"
            for member in document.members {
                let key = member.range.lowerBound
                var lineStart = key
                while bytes[lineStart - 1] == 0x20 || bytes[lineStart - 1] == 0x09 { lineStart -= 1 }
                if lineStart < key && bytes[lineStart - 1] == 0x0A {
                    indent = String(decoding: bytes[lineStart..<key], as: UTF8.self)
                    return
                }
            }
            indent = "  "
        }

        func line(_ depth: Int) -> String {
            newline.isEmpty ? "" : newline + String(repeating: indent, count: depth)
        }
    }
}

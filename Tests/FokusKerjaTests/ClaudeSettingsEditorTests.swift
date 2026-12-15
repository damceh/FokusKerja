import Foundation
import Testing
@testable import FokusKerja

private typealias Editor = ClaudeSettingsEditor

private let existing = #"""
{
  "permissions": {"allow": ["Read", "Bash(echo *)"]},
  "hooks": {
    "PermissionRequest": [
      {"matcher":"Bash|Write","hooks":[{"type":"command","command":"\"$HOME/.orca/agent-hooks/claude-hook.sh\" 2>/dev/null"}]},
      {"hooks":[{"type":"command","command":"echo \"[{,}]\" && printf '\\n'"}]}
    ],
    "Stop": [{"hooks":[{"type":"command","command":"rtk stop"}]}],
    "SessionStart": [{"matcher":"startup","hooks":[{"command":"echo {x},[]"}]}]
  },
  "statusLine": {"command": "echo 🧭 café 東京 \\ \""},
  "nested": [{"hooks":{"Stop":[]}}, [1.00, -2e-2, true, null]]
}
"""#

private func install(_ text: String, events: [ClaudeHookEvent] = ClaudeHookEvent.allCases) throws -> Editor.Installation {
    try Editor.installing(into: text, command: Editor.command, events: events)
}

struct ClaudeSettingsEditorTests {
    @Test(arguments: [
        existing, existing + "\n", "{}", "{  }\n", "{\n}\n", #"{"hooks":{}}"#, #"{"hooks":{"Stop":[]}}"#,
        #"{"hooks":{"Stop":[  ],"PostToolUse":[]},"plugins":true}"#,
        #"{"hooks":{"Stop":[{"hooks":[{"command":"rtk"}]}]},"x":1}"#,
        #"{"\u0068ooks":{"\u0053top":[]},"hooks-notes":"\"{[x]},\""}"#,
        #"{"permissions":{"allow":["echo *"]},"nested":{"hooks":{"Stop":[]}}}"#,
        "{\n  \"hooks\": {\n    \"Stop\": [\n    ]\n  }\n}\n",
        existing.replacingOccurrences(of: "  ", with: "    "),
        existing.replacingOccurrences(of: "  ", with: "\t"),
        existing.replacingOccurrences(of: "\n", with: "\r\n"),
    ])
    func removingRestoresOriginalUTF8AndPreviewShowsOnlyInsertions(original: String) throws {
        let result = try install(original)
        #expect(Editor.isInstalled(in: result.text))
        #expect(try Editor.removing(from: result.text).utf8.elementsEqual(original.utf8))
        #expect(try Editor.removing(from: original).utf8.elementsEqual(original.utf8))
        var withoutInsertions = result.text
        for block in result.additions.reversed() {
            let range = try #require(withoutInsertions.range(of: block, options: .backwards))
            withoutInsertions.removeSubrange(range)
        }
        #expect(withoutInsertions.utf8.elementsEqual(original.utf8))
        let removals = try Editor.removalBlocks(in: result.text)
        #expect(removals.joined().utf8.elementsEqual(result.additions.joined().utf8))
        let again = try install(result.text)
        #expect(again.text.utf8.elementsEqual(result.text.utf8))
        #expect(again.additions.isEmpty)
    }

    @Test func existingGroupsStayFirstAndTheNewCommandsAreAsyncAndUnmatched() throws {
        let result = try install(existing)
        let object = try #require(try JSONSerialization.jsonObject(with: Data(result.text.utf8)) as? [String: Any])
        let hooks = try #require(object["hooks"] as? [String: [[String: Any]]])
        #expect(hooks["PermissionRequest"]?.count == 3)
        #expect(hooks["PermissionRequest"]?.first?["matcher"] as? String == "Bash|Write")
        #expect(hooks["SessionStart"]?.count == 1)
        #expect(hooks["Stop"]?.count == 2)
        for event in ClaudeHookEvent.allCases {
            let group = try #require(hooks[event.rawValue]?.last)
            #expect(Set(group.keys) == ["hooks"])
            let handlers = try #require(group["hooks"] as? [[String: Any]])
            #expect(handlers.count == 1)
            let hook = try #require(handlers.first)
            #expect(hook["type"] as? String == "command")
            #expect(hook["command"] as? String == #""$HOME/Library/Application Support/FokusKerja/claude-hook.sh" 2>/dev/null || true"#)
            #expect(hook["async"] as? Bool == true)
        }
    }

    @Test func partialInstallationAddsOnlyMissingEvents() throws {
        let partial = try install(existing, events: [.stop, .stop, .permissionRequest])
        let completed = try install(partial.text)
        #expect(completed.additions.joined().components(separatedBy: ClaudeHookScript.marker).count - 1 == 5)
        #expect(completed.text.components(separatedBy: ClaudeHookScript.marker).count - 1 == 7)
        #expect(try Editor.removing(from: completed.text).utf8.elementsEqual(existing.utf8))
    }

    @Test(arguments: ["  ", "    ", "\t"], ["\n", "\r\n"])
    func respectsIndentationAndLineEndings(unit: String, newline: String) throws {
        let base = "{\(newline)\(unit)\"mode\": true\(newline)}"
        let result = try install(base, events: [.stop])
        let lines = result.text.components(separatedBy: newline)
        #expect(lines[2] == unit + "\"hooks\": {")
        #expect(lines[3] == unit + unit + "\"Stop\": [")
        #expect(lines[4].hasPrefix(unit + unit + unit + "{\"hooks\":["))
        #expect(result.text.replacingOccurrences(of: newline, with: "").contains("\n") == false)
    }

    @Test(arguments: ["", "\n", "\r\n"])
    func minifiedFilesStayCompact(ending: String) throws {
        let result = try install(#"{"x":true}"# + ending, events: [.stop])
        #expect(result.text.hasPrefix(#"{"x":true,"hooks":{"Stop":[{"hooks":[{"type":"command""#))
        #expect(result.text.hasSuffix("}" + ending))
        #expect(result.text.dropLast(ending.count).contains(where: \.isNewline) == false)
    }

    @Test func markerOutsideAHookCommandIsNotAnInstallation() throws {
        let marker = ClaudeHookScript.marker
        let input = #"{"permissions":["\#(marker)"],"command":"\#(marker)","hooks":{"Stop":[{"matcher":"\#(marker)","hooks":[{"command":"other","note":"\#(marker)"}]}]}}"#
        #expect(Editor.isInstalled(in: input) == false)
        #expect(try Editor.removing(from: input) == input)
        #expect(Editor.isInstalled(in: try install(input).text))
    }

    @Test func removalPreservesGroupsAddedByOtherToolsAfterInstallation() throws {
        let ours = #"{"hooks":[{"command":"FokusKerja/claude-hook.sh"}]}"#
        let other = #"{"hooks":[{"command":"keep"}]}"#
        let input = #"{"hooks":{"Stop":[\#(ours),\#(other),\#(ours),\#(ours),\#(other),\#(ours)]},"keep":1}"#
        let expected = #"{"hooks":{"Stop":[\#(other),\#(other)]},"keep":1}"#
        #expect(try Editor.removing(from: input) == expected)
    }

    @Test func refusesToRemoveAGroupsUnrelatedCommands() {
        let input = #"{"hooks":{"Stop":[{"hooks":[{"command":"FokusKerja/claude-hook.sh"},{"command":"keep"}]}]}}"#
        #expect(throws: Editor.EditError.self) { try Editor.removing(from: input) }
    }

    @Test(arguments: [
        "", "{", "null", "[]", "\u{FEFF}{}", "{\"x\":true,}", #"{"hooks":{},"hooks":{}}"#,
        #"{"hooks":{},"\u0068ooks":{}}"#, #"{"hooks":{"Stop":[],"Stop":[]}}"#,
        #"{"hooks":[]}"#, #"{"hooks":"other"}"#, #"{"hooks":null}"#,
        #"{"permissions":{"allow":[1, ]}}"#, #"{"hooks":{"Stop":[{"hooks":[],}]}}"#,
        #"{"hooks":{"Stop":{}}}"#, #"{"hooks":{"Other":false}}"#,
    ])
    func refusesMalformedOrAmbiguousSettings(text: String) {
        #expect(throws: Editor.EditError.self) { try install(text) }
        #expect(throws: Editor.EditError.self) { try Editor.removing(from: text) }
        #expect(Editor.isInstalled(in: text) == false)
    }

    @Test func validationRejectsAnUnrecognizableCommand() {
        #expect(throws: Editor.EditError.self) {
            try Editor.installing(into: "{}", command: "not ours", events: [.stop])
        }
    }

    @Test func largeSettingsWithSeventeenExistingCommandsRoundTrip() throws {
        let names = ClaudeHookEvent.allCases.map(\.rawValue) + ["SessionStart"]
        let longCommand = String(repeating: "abcdef", count: 590)
        let fields = names.enumerated().map { index, name in
            let groups = (0..<(index == 0 ? 3 : 2)).map { item in
                #"{"matcher":"Bash|Read","hooks":[{"command":"echo \#(index)-\#(item)-\#(longCommand)"}]}"#
            }
            return "\"\(name)\":[" + groups.joined(separator: ",") + "]"
        }
        let text = "{\"hooks\":{" + fields.joined(separator: ",") + "}}"
        let start = ContinuousClock.now
        let result = try install(text)
        let restored = try Editor.removing(from: result.text)
        let elapsed = start.duration(to: .now)
        #expect(restored.utf8.elementsEqual(text.utf8))
        // Typical time is well under 100 ms; the ceiling only guards against a quadratic edit.
        #expect(elapsed < .seconds(2))
    }
}

@Test(.enabled(if: ProcessInfo.processInfo.environment["FOKUSKERJA_SETTINGS_COPY"] != nil))
func RealSettingsCopyRoundTrip() throws {
    let path = try #require(ProcessInfo.processInfo.environment["FOKUSKERJA_SETTINGS_COPY"])
    let url = URL(filePath: path).resolvingSymlinksInPath()
    guard url.lastPathComponent.lowercased() != "settings.json" else {
        Issue.record("Use a separately named copy of the settings file.")
        return
    }
    let original = try Data(contentsOf: url)
    guard let text = String(data: original, encoding: .utf8) else { throw Editor.EditError.notValidJSON }
    let result = try install(text)
    let restored = try Editor.removing(from: result.text)
    let identical = original.elementsEqual(restored.utf8)
    #expect(identical)
    print("\(original.count) bytes, \(result.additions.count) insertions, \(restored.utf8.count) restored bytes")
}

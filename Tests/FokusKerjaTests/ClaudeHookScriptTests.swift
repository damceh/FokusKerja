import Foundation
import Testing
@testable import FokusKerja

func runClaudeHook(home: URL, payload: String) throws {
    try runShell(home: home, payload: payload, options: [])
}

private func runShell(home: URL, payload: String, options: [String]) throws {
    let support = home.appending(path: "Library/Application Support/FokusKerja")
    try ClaudeHookScript.install(into: support)
    let shell = Process()
    shell.executableURL = URL(filePath: "/bin/sh")
    shell.arguments = options + [support.appending(path: "claude-hook.sh").path]
    shell.environment = ["HOME": home.path, "PATH": "/usr/bin:/bin"]
    shell.currentDirectoryURL = home
    let input = Pipe()
    shell.standardInput = input
    try shell.run()
    try input.fileHandleForWriting.write(contentsOf: Data(payload.utf8))
    try input.fileHandleForWriting.close()
    shell.waitUntilExit()
    try #require(shell.terminationReason == .exit)
    try #require(shell.terminationStatus == 0)
}

@Suite(.serialized)
final class ClaudeHookScriptTests {
    private let files = FileManager.default
    private let home = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private var support: URL { home.appending(path: "Library/Application Support/FokusKerja") }
    private var script: URL { support.appending(path: "claude-hook.sh") }
    private var events: URL { support.appending(path: "agent-events/claude") }

    deinit { try? files.removeItem(at: home) }

    @Test func installedScriptPassesSyntaxCheck() throws {
        try runShell(home: home, payload: "", options: ["-n"])
        let text = try String(contentsOf: script, encoding: .utf8)
        #expect(text.hasPrefix("#!/bin/sh\n# FokusKerja agent hook v2."))
        #expect(text.hasSuffix("exit 0\n"))
        #expect(script.path.hasSuffix("/" + ClaudeHookScript.marker))
    }

    @Test func installReplacesOldScriptAndPreservesIdenticalFile() throws {
        try files.createDirectory(at: support, withIntermediateDirectories: true)
        try Data("old script".utf8).write(to: script)
        try ClaudeHookScript.install(into: support)
        #expect(try Data(contentsOf: script) == Data(ClaudeHookScript.contents.utf8))
        let original = try files.attributesOfItem(atPath: script.path)
        #expect(original[.posixPermissions] as? Int == 0o755)
        let inode = try #require(original[.systemFileNumber] as? UInt64)
        let past = Date(timeIntervalSince1970: 1_700_000_000)
        try files.setAttributes([.modificationDate: past], ofItemAtPath: script.path)
        try ClaudeHookScript.install(into: support)
        let current = try files.attributesOfItem(atPath: script.path)
        #expect(current[.systemFileNumber] as? UInt64 == inode)
        #expect(current[.modificationDate] as? Date == past)

        try files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: script.path)
        try ClaudeHookScript.install(into: support)
        let repaired = try files.attributesOfItem(atPath: script.path)
        #expect(repaired[.posixPermissions] as? Int == 0o755)
        #expect(repaired[.modificationDate] as? Date == past)
    }

    private func record(_ payload: String, event: String, session: String = "test-1_A") throws {
        let start = Int(Date.now.timeIntervalSince1970)
        try runClaudeHook(home: home, payload: payload)
        let end = Int(Date.now.timeIntervalSince1970)
        let name = "\(session).json"
        #expect(try files.contentsOfDirectory(atPath: events.path) == [name])
        let text = try String(contentsOf: events.appending(path: name), encoding: .utf8)
        #expect((start...end).contains { second in
            text == "{\"e\":\"\(event)\",\"s\":\"\(session)\",\"t\":\(second)}\n"
        })
    }

    @Test func permissionRequestStoresOnlyEventSessionAndTime() throws {
        try record(#"""
        {
          "session_id": "abc123",
          "transcript_path": "/example/abc123.jsonl",
          "cwd": "/example",
          "hook_event_name": "PermissionRequest",
          "tool_name": "Bash",
          "tool_input": {"command": "echo example"}
        }
        """#, event: "PermissionRequest", session: "abc123")
    }

    @Test(arguments: ["PermissionRequest", "Elicitation", "PostToolUse", "PostToolUseFailure",
                      "Stop", "UserPromptSubmit", "SessionEnd"])
    func acceptsSupportedEvent(_ event: String) throws {
        try record(#"{"session_id":"test-1_A","hook_event_name":"\#(event)"}"#, event: event)
    }

    @Test(arguments: [
        #"{"session_id":"real","hook_event_name":"Notification"}"#,
        #"{"session_id":"real","hook_event_name":"stop"}"#,
        #"{"hook_event_name":"Stop"}"#,
        #"{"session_id":"","hook_event_name":"Stop"}"#,
        #"{"session_id":"../../x","hook_event_name":"Stop"}"#,
        #"{"session_id":"two words","hook_event_name":"Stop"}"#
    ])
    func rejectedPayloadLeavesOnlyInstalledScript(_ payload: String) throws {
        try runClaudeHook(home: home, payload: payload)
        #expect(try files.contentsOfDirectory(atPath: support.path) == ["claude-hook.sh"])
    }

    @Test func escapedSessionInsideToolInputIsIgnored() throws {
        try record(#"{"hook_event_name":"Stop","tool_input":{"text":"\"session_id\":\"evil\""},"session_id":"real"}"#,
                   event: "Stop", session: "real")
    }

    @Test func lastEventReplacesPreviousFile() throws {
        try record(#"{"session_id":"test-1_A","hook_event_name":"Elicitation"}"#, event: "Elicitation")
        try record(#"{"session_id":"test-1_A","hook_event_name":"Stop"}"#, event: "Stop")
    }

    private func seed(_ text: String, session: String = "test-1_A") throws -> URL {
        try files.createDirectory(at: events, withIntermediateDirectories: true)
        let url = events.appending(path: "\(session).json")
        try Data(text.utf8).write(to: url)
        return url
    }

    @Test func anOlderEventNeverReplacesANewerOne() throws {
        let newer = "{\"e\":\"Stop\",\"s\":\"test-1_A\",\"t\":\(Int(Date.now.timeIntervalSince1970) + 100)}\n"
        let url = try seed(newer)
        try runClaudeHook(home: home, payload: #"{"session_id":"test-1_A","hook_event_name":"PermissionRequest"}"#)
        #expect(try String(contentsOf: url, encoding: .utf8) == newer)
        #expect(try files.contentsOfDirectory(atPath: events.path) == ["test-1_A.json"])
    }

    @Test(arguments: [
        "{\"e\":\"Stop\",\"s\":\"test-1_A\",\"t\":1700000000}\n",
        "not an event file\n",
        "",
    ])
    func aNewerEventReplacesAnOlderOrUnreadableOne(existing: String) throws {
        let url = try seed(existing)
        try runClaudeHook(home: home, payload: #"{"session_id":"test-1_A","hook_event_name":"PermissionRequest"}"#)
        #expect(try String(contentsOf: url, encoding: .utf8).hasPrefix("{\"e\":\"PermissionRequest\",\"s\":\"test-1_A\",\"t\":"))
    }

    @Test func anotherSessionsNewerEventDoesNotBlockThisOne() throws {
        let other = "{\"e\":\"Stop\",\"s\":\"other\",\"t\":\(Int(Date.now.timeIntervalSince1970) + 100)}\n"
        let otherURL = try seed(other, session: "other")
        try runClaudeHook(home: home, payload: #"{"session_id":"test-1_A","hook_event_name":"Elicitation"}"#)
        #expect(try String(contentsOf: otherURL, encoding: .utf8) == other)
        #expect(try files.contentsOfDirectory(atPath: events.path).sorted() == ["other.json", "test-1_A.json"])
    }

    @Test func unwritableEventsDirectoryDoesNotFailHook() throws {
        try files.createDirectory(at: events, withIntermediateDirectories: true)
        try files.setAttributes([.posixPermissions: 0o500], ofItemAtPath: events.path)
        defer { try? files.setAttributes([.posixPermissions: 0o700], ofItemAtPath: events.path) }
        try runClaudeHook(home: home, payload: #"{"session_id":"real","hook_event_name":"Stop"}"#)
        #expect(try files.contentsOfDirectory(atPath: events.path).isEmpty)
    }

    @Test func largePayloadIsHandledQuickly() throws {
        let text = String(repeating: "a", count: 400_000)
        let payload = #"{"session_id":"test-1_A","hook_event_name":"PostToolUse","tool_input":{"text":"\#(text)"}}"#
        let elapsed = try ContinuousClock().measure {
            try record(payload, event: "PostToolUse")
        }
        // A generous ceiling that still catches a payload handled in quadratic time.
        #expect(elapsed < .seconds(5))
    }
}

import Foundation
import Testing
@testable import FokusKerja

struct AgentHookEventTests {
    private let time = Date(timeIntervalSince1970: 1_800_000_000)

    @Test(arguments: [
        ("PermissionRequest", AgentHookEvent.Kind.permissionRequest, true),
        ("Elicitation", .elicitation, true),
        ("PostToolUse", .postToolUse, false),
        ("PostToolUseFailure", .postToolUseFailure, false),
        ("Stop", .stop, false),
        ("UserPromptSubmit", .userPromptSubmit, false),
        ("SessionEnd", .sessionEnd, false),
    ] as [(String, AgentHookEvent.Kind, Bool)])
    func latestEventDeterminesWhetherTheSessionNeedsYou(name: String, kind: AgentHookEvent.Kind, starts: Bool) throws {
        let line = #"{"e":"\#(name)","s":"A-z_9","t":1800000000}"# + "\n"
        let event = try #require(AgentHookEvent.parse(Data(line.utf8)))
        #expect(event == AgentHookEvent(kind: kind, sessionID: "A-z_9", time: time))
        #expect(event.kind.startsNeedsYou == starts)
        let count = NeedsYouEvaluator.count(events: [event], transcriptModified: [:], now: time)
        #expect(count == (starts ? 1 : 0))
    }

    @Test(arguments: ["x", String(repeating: "A", count: 128)])
    func acceptsSessionIDLimitsAndUnorderedMembers(id: String) {
        let json = #"{ "t": 0, "s": "\#(id)", "e": "Stop" }"#
        let expected = AgentHookEvent(kind: .stop, sessionID: id, time: Date(timeIntervalSince1970: 0))
        #expect(AgentHookEvent.parse(Data(json.utf8)) == expected)
    }

    @Test(arguments: ["", String(repeating: "x", count: 129), "../x", "a/b", "a.b", "a b", "é", "１２", "K", "x\n"])
    func rejectsInvalidSessionIDs(id: String) throws {
        let encoded = try JSONEncoder().encode(id)
        let json = #"{"e":"Stop","s":\#(String(decoding: encoded, as: UTF8.self)),"t":1}"#
        #expect(AgentHookEvent.isValidSessionID(id) == false)
        #expect(AgentHookEvent.parse(Data(json.utf8)) == nil)
    }

    @Test(arguments: [
        "true", "false", "null", #""1""#, "1.5", "1.0", "1e0", "1E2", "+1", "01", "9223372036854775808", "[]", "{}",
    ])
    func rejectsNonIntegerTimestamps(token: String) {
        let json = #"{"e":"Stop","s":"x","t":\#(token)}"#
        #expect(AgentHookEvent.parse(Data(json.utf8)) == nil)
    }

    @Test(arguments: [
        "", "not JSON", "null", "{}",
        #"[{"e":"Stop","s":"x","t":1}]"#,
        #"{"e":"Stop","s":"x","t":1"#,
        #"{"e":"Stop","s":"x","t":1,}"#,
        #"{"e":"Stop","s":"x","t":1}{}"#,
        #"{"e":"Notification","s":"x","t":1}"#,
        #"{"e":"stop","s":"x","t":1}"#,
        #"{"e":0,"s":"x","t":1}"#,
        #"{"e":"Stop","s":1,"t":1}"#,
        #"{"s":"x","t":1}"#,
        #"{"e":"Stop","t":1}"#,
        #"{"e":"Stop","s":"x"}"#,
        #"{"e":"Stop","s":"x","t":1,"other":1}"#,
        #"{"e":"Stop","s":"x","t":1,"e":"PermissionRequest"}"#,
        #"{"e":"Stop","s":"x","s":"x","t":1}"#,
        #"{"t":1,"e":"Stop","s":"x","t":2}"#,
        #"{"e":"Stop","s":"x","t":1,"\u0074":1}"#,
    ])
    func rejectsAnythingButOneKnownEventWithExactlyThreeFields(json: String) {
        #expect(AgentHookEvent.parse(Data(json.utf8)) == nil)
    }

    @Test(arguments: [(599.9, 1), (600.0, 0), (601.0, 0)])
    func expiresAtTenMinutesWithoutASnapshot(age: TimeInterval, expected: Int) {
        let event = AgentHookEvent(kind: .permissionRequest, sessionID: "x", time: time)
        let count = NeedsYouEvaluator.count(events: [event], transcriptModified: [:], now: time.addingTimeInterval(age))
        #expect(count == expected)
    }

    @Test(arguments: [(-1.0, 1), (1.0, 1), (2.0, 1), (2.1, 0), (3.0, 0)])
    func laterTranscriptWritesClearThePromptAfterTwoSeconds(delay: TimeInterval, expected: Int) {
        let event = AgentHookEvent(kind: .elicitation, sessionID: "x", time: time)
        let modified = ["x": time.addingTimeInterval(delay)]
        let count = NeedsYouEvaluator.count(events: [event], transcriptModified: modified, now: time.addingTimeInterval(10))
        #expect(count == expected)
    }

    @Test func onlyTheMatchingTranscriptClearsItsSession() {
        let events = [
            AgentHookEvent(kind: .permissionRequest, sessionID: "a", time: time),
            AgentHookEvent(kind: .elicitation, sessionID: "b", time: time),
            AgentHookEvent(kind: .permissionRequest, sessionID: "c", time: time),
            AgentHookEvent(kind: .sessionEnd, sessionID: "d", time: time),
        ]
        let now = time.addingTimeInterval(10)
        #expect(NeedsYouEvaluator.count(events: events, transcriptModified: ["a": now, "b": time], now: now) == 2)
    }
}

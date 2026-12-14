import Foundation
import Testing
@testable import FokusKerja

final class FileSystemHookEventSourceTests {
    private let files = FileManager.default
    private let root = FileManager.default.temporaryDirectory.appending(path: "fk-events-\(UUID().uuidString)")
    private let cutoff = Date(timeIntervalSince1970: 1_800_000_000)
    private var source: FileSystemHookEventSource { FileSystemHookEventSource(root: root) }

    deinit { try? files.removeItem(at: root) }

    private func write(_ name: String, id: String, age: TimeInterval = 0) throws {
        let url = root.appending(path: name)
        let record = #"{"e":"PermissionRequest","s":"\#(id)","t":1800000000}"#
        try Data(record.utf8).write(to: url)
        try files.setAttributes([.modificationDate: cutoff.addingTimeInterval(-age)], ofItemAtPath: url.path)
    }

    @Test func readingAndPruningAMissingDirectoryDoNotCreateIt() {
        #expect(source.events(for: .claudeCode).isEmpty)
        source.prune(olderThan: cutoff)
        #expect(files.fileExists(atPath: root.path) == false)
    }

    @Test func onlyRegularFilesMatchingTheirSessionAreRead() throws {
        try files.createDirectory(at: root.appending(path: "folder.json"), withIntermediateDirectories: true)
        try write("one.json", id: "one")
        try write("two_A-2.json", id: "two_A-2")
        try write(".one.123", id: "one")
        try write(".hidden.json", id: "hidden")
        try write("other.txt", id: "other")
        try write("wrong.json", id: "one")
        try write("target.txt", id: "link")
        try files.createSymbolicLink(at: root.appending(path: "link.json"), withDestinationURL: root.appending(path: "target.txt"))
        try Data("not an event".utf8).write(to: root.appending(path: "broken.json"))

        #expect(source.events(for: .claudeCode).map(\.sessionID).sorted() == ["one", "two_A-2"])
        #expect(source.events(for: .omp).isEmpty)
        #expect(AgentKind.omp.hookEventsDirectory == nil)
    }

    @Test func pruningDeletesOnlyOlderEventFilesByModificationTime() throws {
        try files.createDirectory(at: root, withIntermediateDirectories: true)
        try write("old.json", id: "old", age: 1)
        try write("edge.json", id: "edge")
        try write("recent.json", id: "recent", age: -1)
        try write(".old.123", id: "old", age: 1)
        try write("unrelated.json", id: "different", age: 1)
        try write("notes.txt", id: "notes", age: 1)

        source.prune(olderThan: cutoff)

        let remaining = try files.contentsOfDirectory(atPath: root.path).sorted()
        #expect(remaining == [".old.123", "edge.json", "notes.txt", "recent.json", "unrelated.json"])
    }
}

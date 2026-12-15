import Foundation
import Testing
@testable import FokusKerja

@MainActor
struct AppDataEraserTests {
    private struct Workspace {
        let root = FileManager.default.temporaryDirectory.appending(path: "fokuskerja-eraser-\(UUID().uuidString)")
        var support: URL { root.appending(path: "FokusKerja") }
        var neighbour: URL { root.appending(path: "OtherApp") }

        func makeSupportWithFiles() throws {
            try FileManager.default.createDirectory(at: support.appending(path: "agent-events/claude"), withIntermediateDirectories: true)
            try Data("#!/bin/sh".utf8).write(to: support.appending(path: "claude-hook.sh"))
            try Data("{}".utf8).write(to: support.appending(path: "agent-events/claude/session"))
            try FileManager.default.createDirectory(at: neighbour, withIntermediateDirectories: true)
            try Data("keep".utf8).write(to: neighbour.appending(path: "file"))
        }

        func cleanUp() { try? FileManager.default.removeItem(at: root) }
    }

    @Test func removesTheSupportFolderTheSavedPreferencesAndTheLoginItem() throws {
        let work = Workspace()
        defer { work.cleanUp() }
        try work.makeSupportWithFiles()
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        scratch.defaults.set("xp", forKey: "com.fokuskerja.macos.state.v1")
        scratch.defaults.set(true, forKey: "com.fokuskerja.macos.agents.claudeHook.installed.v1")
        let login = FakeLoginItemService(.enabled)

        let failures = AppDataEraser(
            supportDirectory: work.support, defaults: scratch.defaults, domain: scratch.suitePath, loginItem: login
        ).erase()

        #expect(failures.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: work.support.path))
        #expect(scratch.defaults.data(forKey: "com.fokuskerja.macos.state.v1") == nil)
        #expect(scratch.defaults.object(forKey: "com.fokuskerja.macos.agents.claudeHook.installed.v1") == nil)
        #expect(login.unregisterCalls == 1)
    }

    @Test func leavesEverythingElseAlone() throws {
        let work = Workspace()
        defer { work.cleanUp() }
        try work.makeSupportWithFiles()
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }

        _ = AppDataEraser(
            supportDirectory: work.support, defaults: scratch.defaults, domain: scratch.suitePath, loginItem: FakeLoginItemService()
        ).erase()

        #expect(FileManager.default.fileExists(atPath: work.neighbour.appending(path: "file").path))
    }

    @Test func aMissingSupportFolderIsNotAFailure() {
        let work = Workspace()
        defer { work.cleanUp() }
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }

        let failures = AppDataEraser(
            supportDirectory: work.support, defaults: scratch.defaults, domain: scratch.suitePath, loginItem: FakeLoginItemService()
        ).erase()

        #expect(failures.isEmpty)
    }

    @Test func doesNotTouchTheLoginItemWhenItWasNeverRegistered() {
        let work = Workspace()
        defer { work.cleanUp() }
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let login = FakeLoginItemService(.notRegistered)

        _ = AppDataEraser(
            supportDirectory: work.support, defaults: scratch.defaults, domain: scratch.suitePath, loginItem: login
        ).erase()

        #expect(login.unregisterCalls == 0)
    }

    @Test func aFailingStepIsReportedAndTheOthersStillRun() throws {
        let work = Workspace()
        defer { work.cleanUp() }
        try work.makeSupportWithFiles()
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        scratch.defaults.set("xp", forKey: "com.fokuskerja.macos.state.v1")
        let login = FakeLoginItemService(.enabled)
        login.unregisterError = CocoaError(.fileWriteNoPermission)

        let failures = AppDataEraser(
            supportDirectory: work.support, defaults: scratch.defaults, domain: scratch.suitePath, loginItem: login
        ).erase()

        #expect(failures == [.loginItem])
        #expect(!FileManager.default.fileExists(atPath: work.support.path))
        #expect(scratch.defaults.data(forKey: "com.fokuskerja.macos.state.v1") == nil)
    }

    @Test(arguments: ["/", "/Users", "Library/Application Support", "/Users/someone/Documents"])
    func refusesAFolderThatIsNotNamedFokusKerja(path: String) {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let failures = AppDataEraser(
            supportDirectory: URL(filePath: path), defaults: scratch.defaults, domain: scratch.suitePath, loginItem: FakeLoginItemService()
        ).erase()

        #expect(failures == [.supportFolder])
    }
}

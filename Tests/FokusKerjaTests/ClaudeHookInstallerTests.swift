import Foundation
import Testing
@testable import FokusKerja

private typealias Installer = ClaudeHookInstaller
private typealias InstallError = Installer.InstallError

final class ClaudeHookInstallerTests {
    private let files = FileManager.default
    private let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    private var claude: URL { root.appending(path: ".claude") }
    private var settings: URL { claude.appending(path: "settings.json") }
    private var support: URL { root.appending(path: "Library/Application Support/FokusKerja") }
    private var script: URL { support.appending(path: "claude-hook.sh") }
    private let original = #"{"permissions":{"allow":["Read"]},"hooks":{"Stop":[{"hooks":[{"command":"other"}]}]}}"# + "\r\n"
    private let prefix = "settings.json.fokuskerja-backup-"
    private let past = Date(timeIntervalSince1970: 1_700_000_000)

    deinit { try? files.removeItem(at: root) }

    private func installer(at second: TimeInterval = 0, beforeReplace: @escaping @Sendable () throws -> Void = {}) -> Installer {
        Installer(settingsURL: settings, supportDirectory: support,
                  clock: { Date(timeIntervalSince1970: second) }, beforeReplace: beforeReplace)
    }

    private func prepare(_ text: String? = nil, permissions: Int = 0o600) throws {
        try files.createDirectory(at: claude, withIntermediateDirectories: true)
        try Data((text ?? original).utf8).write(to: settings)
        try files.setAttributes([.posixPermissions: permissions, .modificationDate: past], ofItemAtPath: settings.path)
    }

    private func inode(_ url: URL) throws -> UInt64 {
        let attributes = try files.attributesOfItem(atPath: url.path)
        return try #require(attributes[.systemFileNumber] as? UInt64)
    }

    private func mode(_ url: URL) throws -> Int {
        let attributes = try files.attributesOfItem(atPath: url.path)
        return try #require(attributes[.posixPermissions] as? Int)
    }

    private func contents() throws -> Set<String> {
        Set(try files.contentsOfDirectory(atPath: claude.path))
    }

    @Test(arguments: [0o600, 0o640])
    func previewAndConfirmationUseTheSameChangesAndBackupEvenLater(permissions: Int) throws {
        try prepare(permissions: permissions)
        let originalInode = try inode(settings)
        let preview = try installer().preview()
        #expect(preview.settingsPath == settings.path)
        #expect(preview.backupName == prefix + "19700101-000000")
        #expect(preview.additions.isEmpty == false)
        #expect(preview.removals.isEmpty)
        #expect(try inode(settings) == originalInode)
        #expect(try contents() == ["settings.json"])
        #expect(files.fileExists(atPath: support.path) == false)

        let receipt = try installer(at: 60).install(confirming: preview)
        #expect(receipt.backupName == preview.backupName)
        let backup = claude.appending(path: preview.backupName)
        #expect(try Data(contentsOf: backup) == Data(original.utf8))
        #expect(try mode(backup) == permissions)
        #expect(try mode(settings) == permissions)
        #expect(try inode(settings) != originalInode)
        #expect(try mode(script) == 0o755)
        #expect(try Data(contentsOf: script) == Data(ClaudeHookScript.contents.utf8))
        let installed = try String(contentsOf: settings, encoding: .utf8)
        #expect(ClaudeSettingsEditor.isInstalled(in: installed))
        #expect(preview.additions.allSatisfy { installed.contains($0) })
        #expect(preview.additions.joined().contains("other") == false)

        let removal = try installer(at: 120).preview()
        #expect(removal.additions.isEmpty)
        #expect(removal.removals.isEmpty == false)
        #expect(removal.removals.allSatisfy { installed.contains($0) })
        #expect(removal.removals.joined().contains("other") == false)
        #expect(removal.backupName == prefix + "19700101-000200")
        let scriptInode = try inode(script)
        try installer(at: 180).remove(confirming: removal)
        #expect(try contents() == ["settings.json", preview.backupName, removal.backupName])
        let secondBackup = claude.appending(path: removal.backupName)
        #expect(try Data(contentsOf: secondBackup) == Data(installed.utf8))
        #expect(try mode(secondBackup) == permissions)
        #expect(try mode(settings) == permissions)
        #expect(try Data(contentsOf: settings) == Data(original.utf8))
        #expect(try inode(script) == scriptInode)
    }

    @Test func repeatedInstallAndRemoveDoNotReplaceSettingsOrMakeBackups() throws {
        try prepare()
        let hook = installer()
        let first = try #require(try hook.install().backupName)
        let installed = try inode(settings)
        let installedScript = try inode(script)
        try files.setAttributes([.modificationDate: past], ofItemAtPath: settings.path)
        let unchanged = installer { throw InstallError.validationFailed }
        let receipt = try unchanged.install()
        #expect(receipt.backupName == nil)
        #expect(try inode(settings) == installed)
        #expect(try inode(script) == installedScript)
        #expect(try files.attributesOfItem(atPath: settings.path)[.modificationDate] as? Date == past)
        #expect(try contents() == ["settings.json", first])
        try hook.remove()
        let removed = try inode(settings)
        let saved = try contents()
        try unchanged.remove()
        #expect(try inode(settings) == removed)
        #expect(try contents() == saved)
    }

    @Test func sameSecondBackupsRetainTheNewestThreeAndIgnoreLookalikes() throws {
        try prepare()
        let lookalikes = [prefix + "19691231-235958.copy", prefix + "19690230-000000", prefix + "19691231-255959",
                          prefix + "19691231-1234", prefix + "notes", "unrelated-19691231-235959"]
        for name in lookalikes { try Data("keep".utf8).write(to: claude.appending(path: name)) }
        let directory = claude.appending(path: prefix + "19691231-235957")
        try files.createDirectory(at: directory, withIntermediateDirectories: false)
        let link = claude.appending(path: prefix + "19691231-235958")
        try files.createSymbolicLink(at: link, withDestinationURL: settings)
        let untouched = try contents()
        let hook = installer()
        let first = try hook.install()
        let installed = try Data(contentsOf: settings)
        #expect(first.backupName == prefix + "19700101-000000")
        try hook.remove()
        _ = try hook.install()
        let third = prefix + "19700101-000002"
        let fourth = prefix + "19700101-000003"
        let fifth = prefix + "19700101-000004"
        try hook.remove()
        #expect(try contents() == untouched.union([prefix + "19700101-000001", third, fourth]))
        let receipt = try hook.install()
        #expect(receipt.backupName == fifth)
        #expect(try contents() == untouched.union([third, fourth, fifth]))
        #expect(try Data(contentsOf: claude.appending(path: third)) == Data(original.utf8))
        #expect(try Data(contentsOf: claude.appending(path: fourth)) == installed)
        #expect(try Data(contentsOf: claude.appending(path: fifth)) == Data(original.utf8))
        #expect(try files.destinationOfSymbolicLink(atPath: link.path) == settings.path)
    }

    @Test func aBackupClaimedAfterPreviewIsNeverOverwritten() throws {
        try prepare()
        let hook = installer()
        let preview = try hook.preview()
        let occupied = claude.appending(path: preview.backupName)
        try Data("somebody else's backup".utf8).write(to: occupied)
        #expect(throws: InstallError.changedWhileEditing) { try hook.install(confirming: preview) }
        #expect(try Data(contentsOf: occupied) == Data("somebody else's backup".utf8))
        #expect(try Data(contentsOf: settings) == Data(original.utf8))
        #expect(try contents() == ["settings.json", preview.backupName])
    }

    @Test(arguments: [false, true])
    func missingDirectoryOrSettingsAreNotCreated(directoryExists: Bool) throws {
        if directoryExists { try files.createDirectory(at: claude, withIntermediateDirectories: true) }
        let hook = installer()
        #expect(throws: InstallError.unavailable) { try hook.preview() }
        #expect(throws: InstallError.unavailable) { try hook.install() }
        #expect(throws: InstallError.unavailable) { try hook.remove() }
        #expect(files.fileExists(atPath: claude.path) == directoryExists)
        #expect(files.fileExists(atPath: settings.path) == false)
        #expect(files.fileExists(atPath: support.path) == false)
    }

    @Test(arguments: [Data("{".utf8), Data([0xff]), Data()])
    func invalidInputIsNeverBackedUpOrRewritten(input: Data) throws {
        try prepare()
        try input.write(to: settings)
        let hook = installer()
        let expected = ClaudeSettingsEditor.EditError.notValidJSON
        #expect(throws: expected) { try hook.preview() }
        #expect(throws: expected) { try hook.install() }
        #expect(throws: expected) { try hook.remove() }
        #expect(try Data(contentsOf: settings) == input)
        #expect(try contents() == ["settings.json"])
        #expect(files.fileExists(atPath: support.path) == false)
    }

    @Test func editorShapeErrorsEscapeBeforeAnyWrites() throws {
        let input = #"{"hooks":[]}"#
        try prepare(input)
        let hook = installer()
        let expected = ClaudeSettingsEditor.EditError.unexpectedShape("hooks")
        #expect(throws: expected) { try hook.preview() }
        #expect(throws: expected) { try hook.install() }
        #expect(throws: expected) { try hook.remove() }
        #expect(try Data(contentsOf: settings) == Data(input.utf8))
        #expect(try contents() == ["settings.json"])
    }

    @Test(arguments: [false, true])
    func stalePreviewRejectsSameSizeEditsWithRestoredModificationDate(removing: Bool) throws {
        try prepare()
        let hook = installer()
        if removing { _ = try hook.install() }
        try files.setAttributes([.modificationDate: past], ofItemAtPath: settings.path)
        let saved = try contents()
        let preview = try hook.preview()
        let current = try String(contentsOf: settings, encoding: .utf8)
        let updated = Data(current.replacingOccurrences(of: "Read", with: "Edit").utf8)
        try updated.write(to: settings)
        try files.setAttributes([.modificationDate: past], ofItemAtPath: settings.path)
        if removing {
            #expect(throws: InstallError.changedWhileEditing) { try hook.remove(confirming: preview) }
        } else {
            #expect(throws: InstallError.changedWhileEditing) { try hook.install(confirming: preview) }
        }
        #expect(try Data(contentsOf: settings) == updated)
        #expect(try contents() == saved)
    }

    @Test(arguments: [false, true])
    func rejectsAConcurrentSaveOrTouchImmediatelyBeforeReplacement(touchOnly: Bool) throws {
        try prepare()
        let url = settings
        let other = Data(#"{"another":"save"}"#.utf8)
        let hook = installer {
            if touchOnly {
                try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSince1970: 100)], ofItemAtPath: url.path)
            } else {
                try other.write(to: url, options: .atomic)
            }
        }
        #expect(throws: InstallError.changedWhileEditing) { try hook.install() }
        #expect(try Data(contentsOf: settings) == (touchOnly ? Data(original.utf8) : other))
        #expect(try contents() == ["settings.json"])
        #expect(files.fileExists(atPath: support.path) == false)
    }

    @Test func failureAfterReplacementRestoresTheOriginalFile() throws {
        try prepare(permissions: 0o640)
        let previous = try inode(settings)
        let blockedScript = script
        let hook = installer {
            try FileManager.default.createDirectory(at: blockedScript, withIntermediateDirectories: true)
        }
        let preview = try hook.preview()
        #expect(throws: InstallError.unavailable) { try hook.install(confirming: preview) }
        #expect(try inode(settings) == previous)
        #expect(try mode(settings) == 0o640)
        #expect(try files.attributesOfItem(atPath: settings.path)[.modificationDate] as? Date == past)
        #expect(try Data(contentsOf: settings) == Data(original.utf8))
        #expect(try contents() == ["settings.json", preview.backupName])
        #expect(try Data(contentsOf: claude.appending(path: preview.backupName)) == Data(original.utf8))
    }

    @Test(arguments: [false, true])
    func doesNotFollowSettingsOrDirectorySymlinks(directoryLink: Bool) throws {
        try prepare()
        let from = directoryLink ? claude : settings
        let target = root.appending(path: "target")
        try files.moveItem(at: from, to: target)
        try files.createSymbolicLink(at: from, withDestinationURL: target)
        let hook = installer()
        #expect(throws: InstallError.unavailable) { try hook.preview() }
        #expect(throws: InstallError.unavailable) { try hook.install() }
        #expect(throws: InstallError.unavailable) { try hook.remove() }
        #expect(try files.destinationOfSymbolicLink(atPath: from.path) == target.path)
        #expect(try Data(contentsOf: settings) == Data(original.utf8))
        #expect(try contents() == ["settings.json"])
    }

    @Test func linkInsertedDuringReplacementIsNotOverwritten() throws {
        try prepare()
        let target = root.appending(path: "target")
        let url = settings
        let hook = installer {
            try FileManager.default.moveItem(at: url, to: target)
            try FileManager.default.createSymbolicLink(at: url, withDestinationURL: target)
        }
        #expect(throws: InstallError.changedWhileEditing) { try hook.install() }
        #expect(try files.destinationOfSymbolicLink(atPath: settings.path) == target.path)
        #expect(try Data(contentsOf: target) == Data(original.utf8))
        #expect(try contents() == ["settings.json"])
    }

    @Test(arguments: [false, true])
    func scriptInstallAndRefreshRefuseSymlinks(directoryLink: Bool) throws {
        try prepare()
        try files.createDirectory(at: support, withIntermediateDirectories: true)
        let old = Data("#!/bin/sh\n# FokusKerja agent hook v0. Old\n".utf8)
        try old.write(to: script)
        let from = directoryLink ? support : script
        let target = root.appending(path: "target")
        try files.moveItem(at: from, to: target)
        try files.createSymbolicLink(at: from, withDestinationURL: target)
        let hook = installer()
        #expect(throws: InstallError.unavailable) { try hook.repairScript() }
        #expect(throws: InstallError.unavailable) { try hook.install() }
        #expect(try files.destinationOfSymbolicLink(atPath: from.path) == target.path)
        #expect(try Data(contentsOf: script) == old)
        #expect(try Data(contentsOf: settings) == Data(original.utf8))
    }

    @Test func repairRestoresAMissingScriptWithoutReadingClaudeSettings() throws {
        let hook = installer()
        try hook.repairScript()
        #expect(try Data(contentsOf: script) == Data(ClaudeHookScript.contents.utf8))
        #expect(try mode(script) == 0o755)
        #expect(files.fileExists(atPath: claude.path) == false)

        try files.removeItem(at: script)
        try hook.repairScript()
        #expect(try Data(contentsOf: script) == Data(ClaudeHookScript.contents.utf8))
    }

    @Test(arguments: [
        "#!/bin/sh\n# FokusKerja agent hook v0. Old version\n",
        "#!/bin/sh\n# FokusKerja agent hook v1. Previous version\n",
    ])
    func repairUpgradesAnOlderManagedScriptOnce(old: String) throws {
        let hook = installer()
        try files.createDirectory(at: support, withIntermediateDirectories: true)
        try Data(old.utf8).write(to: script)
        try hook.repairScript()
        #expect(try Data(contentsOf: script) == Data(ClaudeHookScript.contents.utf8))
        #expect(try mode(script) == 0o755)
        let repaired = try inode(script)
        try hook.repairScript()
        #expect(try inode(script) == repaired)
    }

    @Test func repairMakesTheCurrentScriptExecutableAgain() throws {
        let hook = installer()
        try hook.repairScript()
        try files.setAttributes([.posixPermissions: 0o644], ofItemAtPath: script.path)
        try hook.repairScript()
        #expect(try mode(script) == 0o755)
        #expect(try Data(contentsOf: script) == Data(ClaudeHookScript.contents.utf8))
    }

    @Test(arguments: [
        "#!/bin/sh\n# FokusKerja agent hook v2. Local edits\n",
        "#!/bin/sh\n# FokusKerja agent hook v999. Future version\n",
        "#!/bin/sh\n# FokusKerja agent hook v0beta. Invalid version\n",
        "#!/bin/sh\n# Different script\n# FokusKerja agent hook v0. Not ours\n",
        "#!/bin/sh\nexit 0\n"
    ])
    func repairLeavesEditedNewerAndUnmanagedScriptsAlone(text: String) throws {
        try files.createDirectory(at: support, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: script)
        try files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: script.path)
        let previous = try inode(script)
        try installer().repairScript()
        #expect(try inode(script) == previous)
        #expect(try mode(script) == 0o600)
        #expect(try Data(contentsOf: script) == Data(text.utf8))
    }
}

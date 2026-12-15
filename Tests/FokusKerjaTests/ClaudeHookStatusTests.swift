import Foundation
import Observation
import Testing
@testable import FokusKerja

@MainActor
final class ClaudeHookStatusTests {
    private let scratch = ScratchDefaults()
    private let files = FileManager.default
    private let root = FileManager.default.temporaryDirectory.appending(path: "fk-status-\(UUID().uuidString)")
    private let original = #"{"theme":"old"}"#
    private var settings: URL { root.appending(path: "claude/settings.json") }
    private var support: URL { root.appending(path: "support") }
    private var script: URL { support.appending(path: "claude-hook.sh") }

    init() throws {
        try files.createDirectory(at: settings.deletingLastPathComponent(), withIntermediateDirectories: true)
        try writeSettings(original)
    }

    isolated deinit {
        scratch.cleanUp()
        try? files.removeItem(at: root)
    }

    private func makeStatus(
        clock: @escaping @Sendable () -> Date = { .now },
        beforeReplace: @escaping @Sendable () throws -> Void = {}
    ) -> ClaudeHookStatus {
        let installer = ClaudeHookInstaller(
            settingsURL: settings, supportDirectory: support, clock: clock, beforeReplace: beforeReplace
        )
        return ClaudeHookStatus(installer: installer, defaults: scratch.defaults)
    }

    private func writeSettings(_ text: String) throws {
        try Data(text.utf8).write(to: settings, options: .atomic)
    }

    private func offerAndWait(_ status: ClaudeHookStatus) async {
        status.offer()
        guard status.isBusy else { return }
        await withCheckedContinuation { continuation in
            withObservationTracking {
                _ = status.isBusy
            } onChange: {
                continuation.resume()
            }
        }
    }

    @Test func disabledClaudeOrClosedDrawerNeverRequestsAPreview() async throws {
        let status = makeStatus(clock: {
            Issue.record("Unexpected backup name request for a hidden hook preview")
            return .now
        })
        #expect(status.phase == .unavailable)
        await status.update(claudeEnabled: false, drawerOpen: true)
        status.offer()
        await status.install()
        #expect(status.phase == .unavailable)
        await status.update(claudeEnabled: true, drawerOpen: false)
        await status.retry()
        await status.remove()
        #expect(status.phase == .unavailable)
        #expect(status.preview == nil)
        #expect(try files.contentsOfDirectory(atPath: settings.deletingLastPathComponent().path) == ["settings.json"])
        #expect(files.fileExists(atPath: support.path) == false)
    }

    @Test func aMissingClaudeFolderIsNotCreatedOrOffered() async throws {
        try files.removeItem(at: settings.deletingLastPathComponent())
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        status.offer()
        await status.install()
        #expect(status.phase == .unavailable)
        #expect(status.preview == nil)
        #expect(try files.contentsOfDirectory(atPath: root.path).isEmpty)
    }

    @Test func notNowPersistsAndAnExplicitOfferReadsTheLatestSettings() async throws {
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        #expect(status.phase == .offered)
        let first = try #require(status.preview)
        #expect(first.additions.isEmpty == false)
        status.decline()
        await status.install()
        #expect(status.phase == .declined)
        #expect(scratch.defaults.bool(forKey: "com.fokuskerja.macos.agents.claudeHook.declined.v1"))
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
        #expect(try files.contentsOfDirectory(atPath: settings.deletingLastPathComponent().path) == ["settings.json"])
        #expect(files.fileExists(atPath: support.path) == false)

        let relaunched = makeStatus()
        await relaunched.update(claudeEnabled: true, drawerOpen: true)
        #expect(relaunched.phase == .declined)
        try writeSettings("{}")
        await offerAndWait(relaunched)
        #expect(relaunched.phase == .offered)
        let current = try #require(relaunched.preview)
        #expect(current.additions != first.additions)
        #expect(try String(contentsOf: settings, encoding: .utf8) == "{}")
        await relaunched.install()
        #expect(relaunched.phase == .installed(backupName: current.backupName))
    }

    @Test func installKeepsItsReceiptAndPreparesAnIndependentRemovalPreview() async throws {
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        let add = try #require(status.preview)
        await status.install()
        #expect(status.phase == .installed(backupName: add.backupName))
        let remove = try #require(status.preview)
        #expect(remove.additions.isEmpty)
        #expect(remove.removals.isEmpty == false)
        #expect(remove.backupName != add.backupName)
        #expect(status.isBusy == false)

        await status.remove()
        #expect(status.phase == .notInstalled)
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
        #expect(files.fileExists(atPath: script.path))
        await status.install()
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
        await offerAndWait(status)
        #expect(status.phase == .offered)
        let reinstall = try #require(status.preview)
        #expect(reinstall.additions == add.additions)
        #expect(reinstall.backupName != remove.backupName)
        await status.install()
        #expect(status.phase == .installed(backupName: reinstall.backupName))
    }

    @Test(arguments: [true, false])
    func closingTheDrawerOrDisablingClaudeInvalidatesConsent(closeDrawer: Bool) async throws {
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        try #require(status.preview != nil)
        await status.update(claudeEnabled: closeDrawer, drawerOpen: !closeDrawer)
        await status.install()
        #expect(status.phase == .unavailable)
        #expect(status.preview == nil)
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)

        let installed = try ClaudeSettingsEditor.installing(
            into: original, command: ClaudeSettingsEditor.command, events: ClaudeHookEvent.allCases
        ).text
        try writeSettings(installed)
        await status.update(claudeEnabled: true, drawerOpen: true)
        #expect(status.phase == .installed(backupName: nil))
        await status.update(claudeEnabled: closeDrawer, drawerOpen: !closeDrawer)
        await status.remove()
        #expect(try String(contentsOf: settings, encoding: .utf8) == installed)
    }

    @Test func aPendingOfferCannotReviveAfterTheDrawerCloses() async throws {
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        status.decline()
        status.offer()
        await status.update(claudeEnabled: true, drawerOpen: false)
        try writeSettings("{")
        await status.update(claudeEnabled: true, drawerOpen: true)
        guard case .failed = status.phase else {
            Issue.record("The new drawer should report malformed settings, not the previous offer")
            return
        }
        #expect(status.preview == nil)
        #expect(status.isBusy == false)
        await status.update(claudeEnabled: true, drawerOpen: false)
        await status.retry()
        #expect(status.phase == .unavailable)
    }

    @Test(arguments: [true, false])
    func changedSettingsRequireANewPreviewAndAnotherButtonPress(installing: Bool) async throws {
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        if !installing { await status.install() }
        let prior = try #require(status.preview)
        let changed = try String(contentsOf: settings, encoding: .utf8).replacingOccurrences(of: "old", with: "new")
        try writeSettings(changed)
        if installing { await status.install() } else { await status.remove() }
        guard case .failed(let message, _) = status.phase else {
            Issue.record("The settings changed after preview")
            return
        }
        #expect(message == "settings.json changed while editing. Nothing was changed. Try again.")
        #expect(status.preview == nil)
        await status.install()
        await status.remove()
        await status.retry()
        #expect(status.phase == (installing ? .offered : .installed(backupName: nil)))
        let current = try #require(status.preview)
        #expect(current != prior)
        #expect(try String(contentsOf: settings, encoding: .utf8) == changed)
    }

    @Test(arguments: [
        (#"{"private":"keep out of clipboard""#, "settings.json is not valid JSON, so FokusKerja left it alone."),
        (#"{"hooks":[]}"#, "settings.json has an unexpected structure, so FokusKerja left it alone.")
    ])
    func invalidSettingsProvideOnlyTheSevenBuiltInGroups(text: String, expectedMessage: String) async throws {
        let status = makeStatus()
        try writeSettings(text)
        await status.update(claudeEnabled: true, drawerOpen: true)
        guard case .failed(let message, let snippet) = status.phase else {
            Issue.record("Invalid settings should provide a manual snippet")
            return
        }
        #expect(message == expectedMessage)
        let command: [String: Any] = ["type": "command", "command": ClaudeSettingsEditor.command, "async": true]
        let groups = Dictionary(uniqueKeysWithValues: ClaudeHookEvent.allCases.map { ($0.rawValue, [["hooks": [command]]]) })
        let expected: NSDictionary = ["hooks": groups]
        let actual = try JSONSerialization.jsonObject(with: Data(snippet.utf8)) as? NSDictionary
        #expect(actual == expected)
        #expect(status.preview == nil)
        try writeSettings(original)
        await status.retry()
        #expect(status.phase == .offered)
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
    }

    @Test(arguments: [true, false])
    func aFailedWriteDoesNotExposeItsDetailsOrKeepConsent(validationFailed: Bool) async throws {
        struct PrivateError: Error { let detail = "private detail" }
        let status = makeStatus(beforeReplace: {
            if validationFailed { throw ClaudeHookInstaller.InstallError.validationFailed }
            throw PrivateError()
        })
        await status.update(claudeEnabled: true, drawerOpen: true)
        await status.install()
        guard case .failed(let message, let snippet) = status.phase else {
            Issue.record("A failed replacement should invalidate consent")
            return
        }
        let expected = validationFailed
            ? "FokusKerja couldn’t verify the changes to settings.json. Try again."
            : "FokusKerja couldn’t check or update the Claude Code hook. Try again."
        #expect(message == expected)
        #expect(snippet.contains("private detail") == false)
        #expect(status.preview == nil)
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
    }

    @Test func aMissingScriptIsRestoredWhenTheHookShowsAsInstalled() async throws {
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        await status.install()
        try files.removeItem(at: script)

        await status.update(claudeEnabled: true, drawerOpen: true)
        guard case .installed = status.phase else {
            Issue.record("An installed hook should still be offered for removal, got \(status.phase)")
            return
        }
        #expect(try String(contentsOf: script, encoding: .utf8) == ClaudeHookScript.contents)
        #expect(try files.attributesOfItem(atPath: script.path)[.posixPermissions] as? Int == 0o755)
    }

    @Test func aMissingScriptIsRestoredAtLaunchOnlyForAKnownInstallation() async throws {
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        await status.install()
        try files.removeItem(at: script)
        await makeStatus().refreshScriptAtLaunch()
        #expect(try String(contentsOf: script, encoding: .utf8) == ClaudeHookScript.contents)

        await status.remove()
        try files.removeItem(at: script)
        await makeStatus().refreshScriptAtLaunch()
        #expect(files.fileExists(atPath: script.path) == false)
    }

    @Test func launchMaintainsOnlyAKnownInstallationAndNeverPreviewsSettings() async throws {
        try files.createDirectory(at: support, withIntermediateDirectories: true)
        let old = "#!/bin/sh\n# FokusKerja agent hook v0.\nexit 0\n"
        try Data(old.utf8).write(to: script)
        @MainActor func launch() async {
            let fresh = makeStatus(clock: {
                Issue.record("Launch must not request a settings preview")
                return .now
            })
            await fresh.refreshScriptAtLaunch()
            #expect(fresh.phase == .unavailable)
        }
        await launch()
        #expect(try String(contentsOf: script, encoding: .utf8) == old)

        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        await status.install()
        try Data(old.utf8).write(to: script)
        await launch()
        #expect(try String(contentsOf: script, encoding: .utf8) == ClaudeHookScript.contents)

        await status.remove()
        try Data(old.utf8).write(to: script)
        await launch()
        #expect(try String(contentsOf: script, encoding: .utf8) == old)
    }

    // MARK: Removal requested from the menu ("Remove All Data & Hook…")

    @Test func theInstallReceiptIsReadFromTheAppsOwnPreferencesWithoutTouchingSettings() async throws {
        let status = makeStatus(clock: {
            Issue.record("The receipt must not read settings.json")
            return .now
        })
        #expect(status.hasInstallReceipt == false)

        scratch.defaults.set(true, forKey: "com.fokuskerja.macos.agents.claudeHook.installed.v1")

        #expect(status.hasInstallReceipt)
        #expect(status.phase == .unavailable)
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
    }

    @Test func aRemovalRequestLetsTheHookBeRemovedWithClaudeSwitchedOffAndReportsWhenDone() async throws {
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        await status.install()
        var finished = 0
        status.onRemovalFinished = { finished += 1 }
        status.requestRemoval()
        #expect(status.isRemovalRequested)

        await status.remove()

        #expect(finished == 1)
        #expect(status.isRemovalRequested == false)
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
    }

    @Test func removingTheHookByHandDoesNotReportAFinishedRemovalRequest() async throws {
        let status = makeStatus()
        await status.update(claudeEnabled: true, drawerOpen: true)
        await status.install()
        var finished = 0
        status.onRemovalFinished = { finished += 1 }

        await status.remove()

        #expect(finished == 0)
    }

    @Test func cancellingARemovalRequestClearsIt() {
        let status = makeStatus()
        status.requestRemoval()
        status.cancelRemoval()
        #expect(status.isRemovalRequested == false)
    }

    @Test func aRemovalRequestFinishesAtOnceWhenTheHookIsAlreadyGone() async throws {
        // The receipt says installed, but the entry was removed by hand since.
        scratch.defaults.set(true, forKey: "com.fokuskerja.macos.agents.claudeHook.installed.v1")
        let status = makeStatus()
        var finished = 0
        status.onRemovalFinished = { finished += 1 }
        status.requestRemoval()

        await status.update(claudeEnabled: true, drawerOpen: true)

        #expect(finished == 1)
        #expect(status.isRemovalRequested == false)
    }

    @Test func backingOutWhileTheHookIsBeingRemovedStillFinishesTheRemovalRequest() async throws {
        let gate = LockedBox(false)          // arms the block only for the removal edit
        let reached = DispatchSemaphore(value: 0)
        let proceed = DispatchSemaphore(value: 0)
        let status = makeStatus(beforeReplace: {
            guard gate.value else { return }
            reached.signal()
            // Bounded, so a regression fails the test instead of hanging it.
            _ = proceed.wait(timeout: .now() + 10)
        })
        await status.update(claudeEnabled: true, drawerOpen: true)
        await status.install()
        var finished = 0
        status.onRemovalFinished = { finished += 1 }
        status.requestRemoval()
        gate.mutate { $0 = true }

        let removal = Task { await status.remove() }
        let editStarted = await withCheckedContinuation { (continuation: CheckedContinuation<Bool, Never>) in
            DispatchQueue.global().async {
                continuation.resume(returning: reached.wait(timeout: .now() + 10) == .success)
            }
        }
        // The edit is under way. The popover closes now, which asks to cancel the request.
        status.cancelRemoval()
        proceed.signal()   // always release the edit, even when it never started
        await removal.value

        #expect(editStarted)
        #expect(finished == 1)
        #expect(try String(contentsOf: settings, encoding: .utf8) == original)
    }
}

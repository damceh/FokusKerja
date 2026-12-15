import Foundation
import Testing
@testable import FokusKerja

@MainActor
private final class FakePrompts: RemovalPrompting {
    var hookChoice: HookRemovalChoice = .reviewRemoval
    var confirms = true
    private(set) var hookAsked = 0
    private(set) var confirmAsked = 0
    private(set) var reported: [[AppDataEraser.Failure]] = []

    func askToRemoveHookFirst() -> HookRemovalChoice { hookAsked += 1; return hookChoice }
    func confirmErase() -> Bool { confirmAsked += 1; return confirms }
    func report(_ failures: [AppDataEraser.Failure]) { reported.append(failures) }
}

@MainActor
struct RemoveAllDataFlowTests {
    private final class Spy {
        var erased = 0
        var swept = 0
        var quit = 0
        var hookRemovalShown = 0
        /// What each erase attempt returns, in order; further attempts return no failures.
        var attempts: [[AppDataEraser.Failure]] = []
    }

    private struct Setup {
        let flow: RemoveAllDataFlow
        let prompts: FakePrompts
        let status: ClaudeHookStatus
        let spy: Spy
        let scratch: ScratchDefaults
    }

    private func makeSetup(hookInstalled: Bool) -> Setup {
        let scratch = ScratchDefaults()
        scratch.defaults.set(hookInstalled, forKey: "com.fokuskerja.macos.agents.claudeHook.installed.v1")
        let status = ClaudeHookStatus(installer: ClaudeHookInstaller(
            settingsURL: URL(filePath: "/nonexistent/settings.json"),
            supportDirectory: URL(filePath: "/nonexistent/support")
        ), defaults: scratch.defaults)
        let prompts = FakePrompts()
        let spy = Spy()
        let flow = RemoveAllDataFlow(
            hookStatus: status,
            prompts: prompts,
            erase: { spy.erased += 1; return spy.attempts.isEmpty ? [] : spy.attempts.removeFirst() },
            sweepPreferences: { spy.swept += 1 },
            showHookRemoval: { spy.hookRemovalShown += 1 },
            quit: { spy.quit += 1 }
        )
        return Setup(flow: flow, prompts: prompts, status: status, spy: spy, scratch: scratch)
    }

    @Test func withoutAHookItAsksOnceThenErasesAndQuits() {
        let s = makeSetup(hookInstalled: false)
        defer { s.scratch.cleanUp() }

        s.flow.start()

        #expect(s.prompts.hookAsked == 0)
        #expect(s.prompts.confirmAsked == 1)
        #expect(s.spy.erased == 1)
        #expect(s.spy.quit == 1)
    }

    @Test func decliningTheConfirmationChangesNothing() {
        let s = makeSetup(hookInstalled: false)
        defer { s.scratch.cleanUp() }
        s.prompts.confirms = false

        s.flow.start()

        #expect(s.spy.erased == 0)
        #expect(s.spy.quit == 0)
    }

    @Test func withAHookItSendsTheUserToTheDrawerFirstAndErasesNothingYet() {
        let s = makeSetup(hookInstalled: true)
        defer { s.scratch.cleanUp() }

        s.flow.start()

        #expect(s.prompts.hookAsked == 1)
        #expect(s.status.isRemovalRequested)
        #expect(s.spy.hookRemovalShown == 1)
        #expect(s.prompts.confirmAsked == 0)
        #expect(s.spy.erased == 0)
        #expect(s.spy.quit == 0)
    }

    @Test func onceTheHookIsRemovedItAsksToEraseAndQuits() async {
        let s = makeSetup(hookInstalled: true)
        defer { s.scratch.cleanUp() }
        s.flow.start()

        s.status.onRemovalFinished?()
        // The flow continues in its own main-actor task; wait for it instead of guessing one yield.
        for _ in 0..<1_000 where s.spy.quit == 0 { await Task.yield() }

        #expect(s.prompts.confirmAsked == 1)
        #expect(s.spy.erased == 1)
        #expect(s.spy.quit == 1)
    }

    @Test func cancellingAtTheHookStepDoesNothing() {
        let s = makeSetup(hookInstalled: true)
        defer { s.scratch.cleanUp() }
        s.prompts.hookChoice = .cancel

        s.flow.start()

        #expect(s.status.isRemovalRequested == false)
        #expect(s.spy.hookRemovalShown == 0)
        #expect(s.spy.erased == 0)
    }

    @Test func continuingWithoutRemovingTheHookStillAsksBeforeErasing() {
        let s = makeSetup(hookInstalled: true)
        defer { s.scratch.cleanUp() }
        s.prompts.hookChoice = .continueWithoutRemoving

        s.flow.start()

        #expect(s.status.isRemovalRequested == false)
        #expect(s.spy.hookRemovalShown == 0)
        #expect(s.prompts.confirmAsked == 1)
        #expect(s.spy.erased == 1)
    }

    @Test func aFailureIsRetriedOnceAndOnlyTheFinalStateIsReported() {
        let s = makeSetup(hookInstalled: false)
        defer { s.scratch.cleanUp() }
        s.spy.attempts = [[.supportFolder, .loginItem], [.supportFolder]]

        s.flow.start()

        #expect(s.spy.erased == 2)
        #expect(s.prompts.reported == [[.supportFolder]])
        #expect(s.spy.quit == 1)
    }

    @Test func aFailureThatTheRetryFixesIsNeverReported() {
        let s = makeSetup(hookInstalled: false)
        defer { s.scratch.cleanUp() }
        s.spy.attempts = [[.loginItem], []]

        s.flow.start()

        #expect(s.spy.erased == 2)
        #expect(s.prompts.reported.isEmpty)
        #expect(s.spy.quit == 1)
    }

    @Test func afterTheReportOnlyThePreferencesAreSweptAgainBecauseTheDialogRunsAModalLoop() {
        let s = makeSetup(hookInstalled: false)
        defer { s.scratch.cleanUp() }
        s.spy.attempts = [[.loginItem], [.loginItem]]

        s.flow.start()

        // Anything the app wrote back while the dialog was open goes again; nothing else is retried.
        #expect(s.spy.erased == 2)
        #expect(s.spy.swept == 1)
    }

    @Test func aCleanEraseRunsOnceAndNeedsNoSweep() {
        let s = makeSetup(hookInstalled: false)
        defer { s.scratch.cleanUp() }

        s.flow.start()

        #expect(s.spy.erased == 1)
        #expect(s.spy.swept == 0)
    }
}

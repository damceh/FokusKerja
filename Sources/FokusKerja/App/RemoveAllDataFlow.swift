import Foundation

enum HookRemovalChoice {
    /// Open the drawer on the hook's removal preview.
    case reviewRemoval
    /// Erase FokusKerja's own data and leave the hook entry in `settings.json`.
    case continueWithoutRemoving
    case cancel
}

/// What the "Remove All Data & Hook…" flow asks the user. Real alerts in the app, fakes in tests.
@MainActor
protocol RemovalPrompting {
    func askToRemoveHookFirst() -> HookRemovalChoice
    func confirmErase() -> Bool
    func report(_ failures: [AppDataEraser.Failure])
}

/// "Remove All Data & Hook…": takes the Claude Code hook out first, if FokusKerja added one, then
/// erases FokusKerja's own data and quits.
///
/// The hook is removed in the drawer, by `ClaudeHookInstaller.remove` after its usual preview and
/// button press, so the rule that `settings.json` is only read for a visible, open drawer holds.
/// Whether a hook exists is known from the app's own receipt, without reading that file.
@MainActor
final class RemoveAllDataFlow {
    private let hookStatus: ClaudeHookStatus
    private let prompts: any RemovalPrompting
    private let erase: () -> [AppDataEraser.Failure]
    private let sweepPreferences: () -> Void
    private let showHookRemoval: () -> Void
    private let quit: () -> Void

    init(
        hookStatus: ClaudeHookStatus,
        prompts: any RemovalPrompting,
        erase: @escaping () -> [AppDataEraser.Failure],
        sweepPreferences: @escaping () -> Void,
        showHookRemoval: @escaping () -> Void,
        quit: @escaping () -> Void
    ) {
        self.hookStatus = hookStatus
        self.prompts = prompts
        self.erase = erase
        self.sweepPreferences = sweepPreferences
        self.showHookRemoval = showHookRemoval
        self.quit = quit
    }

    func start() {
        guard hookStatus.hasInstallReceipt else {
            confirmAndErase()
            return
        }
        switch prompts.askToRemoveHookFirst() {
        case .cancel:
            return
        case .continueWithoutRemoving:
            confirmAndErase()
        case .reviewRemoval:
            hookStatus.onRemovalFinished = { [weak self] in
                // Let the removal finish updating its own state before an alert blocks the main thread.
                Task { @MainActor in self?.confirmAndErase() }
            }
            hookStatus.requestRemoval()
            showHookRemoval()
        }
    }

    private func confirmAndErase() {
        guard prompts.confirmErase() else { return }
        var failures = erase()
        // One retry, so the report below describes the final state, not a first attempt.
        if !failures.isEmpty { failures = erase() }
        if !failures.isEmpty {
            prompts.report(failures)
            // The report is a modal alert, and a modal loop lets the running app write its state
            // back. Sweep the preferences once more; nothing else is retried after the report.
            sweepPreferences()
        }
        // Quit even after a partial failure: a running app would keep writing its state.
        quit()
    }
}

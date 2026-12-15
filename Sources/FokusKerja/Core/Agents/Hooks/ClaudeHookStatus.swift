import Foundation
import Observation

@MainActor
@Observable
final class ClaudeHookStatus {
    enum Phase: Equatable {
        case unavailable
        case notInstalled
        case offered
        case installed(backupName: String?)
        case declined
        case failed(message: String, snippet: String)
    }

    private static let declinedKey = "com.fokuskerja.macos.agents.claudeHook.declined.v1"
    private static let installedKey = "com.fokuskerja.macos.agents.claudeHook.installed.v1"

    private(set) var phase: Phase = .unavailable
    private(set) var preview: ClaudeHookInstaller.Preview?
    private(set) var isBusy = false
    /// `true` from the moment the user chooses "Remove All Data & Hook…" until the hook is removed
    /// or they back out. While it is on, the removal controls show even with Claude Code switched
    /// off, because the user has just asked for exactly that edit.
    private(set) var isRemovalRequested = false

    /// Called once when the hook was removed while a removal was requested.
    @ObservationIgnored var onRemovalFinished: (() -> Void)?
    /// `true` while the edit that removes the hook for a requested removal is under way. Backing out
    /// (closing the popover) cannot cancel an edit that already started, and must not lose its result.
    @ObservationIgnored private var isRemovalCommitted = false

    @ObservationIgnored private let files: Files
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var canReadSettings = false
    @ObservationIgnored private var previewTask: Task<Void, Never>?

    init(installer: ClaudeHookInstaller = ClaudeHookInstaller(), defaults: UserDefaults = .standard) {
        files = Files(installer)
        self.defaults = defaults
    }

    isolated deinit { previewTask?.cancel() }

    /// Whether FokusKerja's own receipt says it added the hook. Reads only FokusKerja's preferences,
    /// never `settings.json`, so it is safe to ask at any time.
    var hasInstallReceipt: Bool { defaults.bool(forKey: Self.installedKey) }

    func requestRemoval() { isRemovalRequested = true }
    func cancelRemoval() {
        guard !isRemovalCommitted else { return }
        isRemovalRequested = false
    }

    func update(claudeEnabled: Bool, drawerOpen: Bool) async {
        guard !Task.isCancelled else { return }
        canReadSettings = claudeEnabled && drawerOpen
        phase = .unavailable
        preview = nil
        if let previewTask {
            previewTask.cancel()
            self.previewTask = nil
            isBusy = false
        }
        // A confirmed edit finishes even if the drawer closes. It checks eligibility again afterwards.
        guard canReadSettings, !isBusy else { return }
        await startPreview().value
    }

    func retry() async {
        guard canReadSettings, !isBusy, !Task.isCancelled, case .failed = phase else { return }
        await startPreview().value
    }

    func offer() {
        guard canReadSettings, !isBusy, phase == .declined || phase == .notInstalled else { return }
        startPreview(explicitOffer: true)
    }

    func decline() {
        guard phase == .offered, !isBusy else { return }
        defaults.set(true, forKey: Self.declinedKey)
        preview = nil
        phase = .declined
    }

    func install() async {
        guard phase == .offered else { return }
        await edit(installing: true)
    }

    func remove() async {
        guard case .installed = phase else { return }
        await edit(installing: false)
    }

    func refreshScriptAtLaunch() async {
        guard defaults.bool(forKey: Self.installedKey) else { return }
        await files.refreshScript()
    }

    @discardableResult
    private func startPreview(backupName: String? = nil, explicitOffer: Bool = false) -> Task<Void, Never> {
        isBusy = true
        let task = Task { [weak self, files] in
            let result = await files.preview()
            guard !Task.isCancelled, let self else { return }
            self.previewTask = nil
            self.isBusy = false
            switch result {
            case .success(let current):
                let installed = current.additions.isEmpty
                if self.defaults.bool(forKey: Self.installedKey) != installed {
                    self.defaults.set(installed, forKey: Self.installedKey)
                }
                if !installed, self.isRemovalRequested {
                    // The hook is already gone, so there is nothing left to remove.
                    self.isRemovalRequested = false
                    self.onRemovalFinished?()
                }
                if installed {
                    self.preview = current
                    self.phase = .installed(backupName: backupName)
                } else if !explicitOffer && self.defaults.bool(forKey: Self.declinedKey) {
                    self.preview = nil
                    self.phase = .declined
                } else {
                    self.preview = current
                    self.phase = .offered
                }
            case .failure(let error):
                self.fail(error)
            }
        }
        previewTask = task
        return task
    }

    private func edit(installing: Bool) async {
        guard canReadSettings, !isBusy, !Task.isCancelled, let preview else { return }
        isBusy = true
        let completesRemoval = !installing && isRemovalRequested
        if completesRemoval { isRemovalCommitted = true }
        defer { isRemovalCommitted = false }
        do {
            let backupName = try await files.edit(installing: installing, confirming: preview)
            defaults.set(installing, forKey: Self.installedKey)
            defaults.set(!installing, forKey: Self.declinedKey)
            isBusy = false
            if completesRemoval {
                isRemovalRequested = false
                onRemovalFinished?()
            }
            guard canReadSettings else { return }
            if installing {
                await startPreview(backupName: backupName).value
            } else {
                self.preview = nil
                phase = .notInstalled
            }
        } catch {
            isBusy = false
            // The edit failed and nobody is looking at the drawer: drop the request instead of
            // leaving removal controls to appear the next time it opens.
            if completesRemoval, !canReadSettings { isRemovalRequested = false }
            guard canReadSettings else { return }
            if phase == .unavailable {
                await startPreview().value
            } else {
                fail(error)
            }
        }
    }

    private func fail(_ error: Error) {
        preview = nil
        let message: String
        switch error {
        case ClaudeHookInstaller.InstallError.unavailable where phase == .unavailable:
            phase = .unavailable
            return
        case ClaudeHookInstaller.InstallError.changedWhileEditing:
            message = String(localized: "settings.json changed while editing. Nothing was changed. Try again.")
        case ClaudeSettingsEditor.EditError.notValidJSON:
            message = String(localized: "settings.json is not valid JSON, so FokusKerja left it alone.")
        case ClaudeSettingsEditor.EditError.unexpectedShape:
            message = String(localized: "settings.json has an unexpected structure, so FokusKerja left it alone.")
        case ClaudeSettingsEditor.EditError.validationFailed, ClaudeHookInstaller.InstallError.validationFailed:
            message = String(localized: "FokusKerja couldn’t verify the changes to settings.json. Try again.")
        default:
            message = String(localized: "FokusKerja couldn’t check or update the Claude Code hook. Try again.")
        }
        phase = .failed(message: message, snippet: Self.snippet)
    }

    // Only built-in constants enter the clipboard, never text from the user's settings or an error.
    private static let snippet = try! ClaudeSettingsEditor.installing(
        into: "{}", command: ClaudeSettingsEditor.command, events: ClaudeHookEvent.allCases
    ).text

    /// Serialize script maintenance with edits and keep synchronous file work off the main actor.
    private actor Files {
        private let installer: ClaudeHookInstaller

        init(_ installer: ClaudeHookInstaller) { self.installer = installer }

        func preview() -> Result<ClaudeHookInstaller.Preview, Error> {
            Result {
                try Task.checkCancellation()
                let preview = try installer.preview()
                // An entry whose script is gone does nothing, so restore the app's own file
                // before the drawer reports the hook as active.
                if preview.additions.isEmpty { try installer.repairScript() }
                return preview
            }
        }

        func edit(installing: Bool, confirming preview: ClaudeHookInstaller.Preview) throws -> String? {
            if installing { return try installer.install(confirming: preview).backupName }
            try installer.remove(confirming: preview)
            return nil
        }

        func refreshScript() {
            // Startup maintenance is best effort. Never repair settings at launch.
            try? installer.repairScript()
        }
    }
}

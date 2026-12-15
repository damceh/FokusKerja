import Foundation
import os

/// Deletes what FokusKerja itself keeps: its Application Support folder (the hook script and the
/// agent events), its saved preferences (XP, streaks, settings) and its login item.
///
/// It never touches another tool's files. The Claude Code hook entry in `~/.claude/settings.json`
/// is removed only by `ClaudeHookInstaller.remove`, after a preview and a button press, never here.
@MainActor
struct AppDataEraser {
    enum Failure: Equatable {
        case supportFolder
        case loginItem
    }

    static let defaultSupportDirectory = URL.homeDirectory.appending(path: "Library/Application Support/FokusKerja")

    private static let logger = Logger(subsystem: "com.fokuskerja.macos", category: "erase")

    private let supportDirectory: URL
    private let defaults: UserDefaults
    private let domain: String
    private let loginItem: any LoginItemService

    init(
        supportDirectory: URL = AppDataEraser.defaultSupportDirectory,
        defaults: UserDefaults = .standard,
        domain: String = Bundle.main.bundleIdentifier ?? "com.fokuskerja.macos",
        loginItem: any LoginItemService = SystemLoginItemService()
    ) {
        self.supportDirectory = supportDirectory
        self.defaults = defaults
        self.domain = domain
        self.loginItem = loginItem
    }

    /// Runs every step even when one fails, and returns the ones that did.
    func erase() -> [Failure] {
        var failures: [Failure] = []

        if loginItem.status == .enabled || loginItem.status == .requiresApproval {
            do { try loginItem.unregister() } catch {
                Self.logger.error("Removing the login item failed: \(String(describing: error), privacy: .public)")
                failures.append(.loginItem)
            }
        }

        if !removeSupportDirectory() { failures.append(.supportFolder) }

        removePreferences()
        return failures
    }

    /// Removes the saved preferences. Cannot fail, so it can be repeated safely.
    func removePreferences() {
        defaults.removePersistentDomain(forName: domain)
        defaults.synchronize()
    }

    private func removeSupportDirectory() -> Bool {
        // A guard against a mistaken path: this must be a folder named for the app.
        guard supportDirectory.lastPathComponent == "FokusKerja", supportDirectory.pathComponents.count > 3 else {
            Self.logger.error("Refusing to delete a folder that is not FokusKerja's own")
            return false
        }
        guard FileManager.default.fileExists(atPath: supportDirectory.path) else { return true }
        do {
            try FileManager.default.removeItem(at: supportDirectory)
            return true
        } catch {
            Self.logger.error("Removing the support folder failed: \(String(describing: error), privacy: .public)")
            return false
        }
    }
}

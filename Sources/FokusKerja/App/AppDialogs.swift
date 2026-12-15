import AppKit

/// The real alerts behind the status item menu. This app has no Dock icon and no menu bar of its
/// own, so each alert first brings the app forward, or it would open behind other windows.
@MainActor
enum AppDialogs {
    static func showAbout() {
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [:])
    }

    static func show(_ content: UpdateAlertContent) {
        let alert = NSAlert()
        alert.messageText = content.title
        alert.informativeText = content.message
        alert.addButton(withTitle: content.primaryButton)
        if let secondary = content.secondaryButton { alert.addButton(withTitle: secondary) }
        NSApp.activate()
        if alert.runModal() == .alertFirstButtonReturn, let link = content.link {
            NSWorkspace.shared.open(link)
        }
    }

    static func showLoginItemNeedsApproval() {
        let alert = NSAlert()
        alert.messageText = String(localized: "Approve FokusKerja in Login Items")
        alert.informativeText = String(localized: "macOS needs your approval before FokusKerja can open at login. System Settings is open on Login Items.")
        alert.addButton(withTitle: String(localized: "OK"))
        NSApp.activate()
        alert.runModal()
    }

    static func showLoginItemFailed() {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = String(localized: "Couldn’t change Launch at Login")
        alert.informativeText = String(localized: "FokusKerja has to run from the app bundle, ideally from Applications. You can also change it in System Settings > General > Login Items.")
        alert.addButton(withTitle: String(localized: "OK"))
        NSApp.activate()
        alert.runModal()
    }
}

/// The alerts of the "Remove All Data & Hook…" flow.
@MainActor
struct SystemRemovalPrompts: RemovalPrompting {
    func askToRemoveHookFirst() -> HookRemovalChoice {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = String(localized: "Remove the Claude Code hook first?")
        alert.informativeText = String(localized: """
            FokusKerja added a hook to ~/.claude/settings.json. Remove it first, so Claude Code does \
            not keep calling a script that is about to be deleted. You will see exactly what changes \
            before anything is edited.
            """)
        alert.addButton(withTitle: String(localized: "Review Hook Removal"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        alert.addButton(withTitle: String(localized: "Continue Without Removing"))
        NSApp.activate()
        switch alert.runModal() {
        case .alertFirstButtonReturn: return .reviewRemoval
        case .alertThirdButtonReturn: return .continueWithoutRemoving
        default: return .cancel
        }
    }

    func confirmErase() -> Bool {
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = String(localized: "Delete all FokusKerja data?")
        alert.informativeText = String(localized: """
            This deletes your XP, level, streak, today's progress, your settings and the hook script, \
            then quits FokusKerja. It cannot be undone. Move FokusKerja.app to the Trash yourself afterwards.
            """)
        let delete = alert.addButton(withTitle: String(localized: "Delete and Quit"))
        delete.hasDestructiveAction = true
        alert.addButton(withTitle: String(localized: "Cancel"))
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }

    func report(_ failures: [AppDataEraser.Failure]) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = String(localized: "Some data could not be deleted")
        var lines: [String] = []
        if failures.contains(.supportFolder) {
            lines.append(String(localized: "• ~/Library/Application Support/FokusKerja is still there. Delete it in Finder."))
        }
        if failures.contains(.loginItem) {
            lines.append(String(localized: "• The login item is still registered. Remove it in System Settings > General > Login Items."))
        }
        alert.informativeText = lines.joined(separator: "\n") + "\n\n" + String(localized: "FokusKerja will quit now.")
        alert.addButton(withTitle: String(localized: "OK"))
        NSApp.activate()
        alert.runModal()
    }
}

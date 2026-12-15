import AppKit

/// The menu shown when the status item is right-clicked (or control-clicked): About, an opt-in
/// update check, Launch at Login, a full reset, and Quit.
@MainActor
final class StatusItemMenuController: NSObject, NSMenuDelegate {
    struct Actions {
        var about: () -> Void
        var checkForUpdates: () -> Void
        var toggleLaunchAtLogin: () -> Void
        var removeAllData: () -> Void
    }

    let menu = NSMenu()

    private let launchAtLogin: LaunchAtLogin
    private let actions: Actions
    private let launchItem: NSMenuItem

    init(launchAtLogin: LaunchAtLogin, actions: Actions) {
        self.launchAtLogin = launchAtLogin
        self.actions = actions
        launchItem = NSMenuItem(title: String(localized: "Launch at Login"), action: nil, keyEquivalent: "")
        super.init()

        menu.autoenablesItems = false
        menu.delegate = self

        menu.addItem(item(String(localized: "About FokusKerja"), #selector(about)))
        menu.addItem(item(String(localized: "Check for Updates…"), #selector(checkForUpdates)))
        menu.addItem(.separator())
        launchItem.target = self
        launchItem.action = #selector(toggleLaunchAtLogin)
        menu.addItem(launchItem)
        menu.addItem(.separator())
        menu.addItem(item(String(localized: "Remove All Data & Hook…"), #selector(removeAllData)))
        menu.addItem(.separator())
        let quit = NSMenuItem(title: String(localized: "Quit FokusKerja"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.keyEquivalentModifierMask = .command
        quit.target = NSApplication.shared
        menu.addItem(quit)

        refreshLaunchItem()
    }

    /// The system, not this app, owns the login item, so the checkmark is re-read on every open.
    func menuNeedsUpdate(_ menu: NSMenu) {
        refreshLaunchItem()
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func refreshLaunchItem() {
        launchItem.state = switch launchAtLogin.menuState {
        case .on: .on
        case .pendingApproval: .mixed
        case .off: .off
        }
    }

    @objc private func about() { actions.about() }
    @objc private func checkForUpdates() { actions.checkForUpdates() }
    @objc private func toggleLaunchAtLogin() { actions.toggleLaunchAtLogin() }
    @objc private func removeAllData() { actions.removeAllData() }
}

import AppKit
import Testing
@testable import FokusKerja

@MainActor
struct StatusItemMenuTests {
    private final class Calls {
        var about = 0, updates = 0, login = 0, removal = 0
    }

    private func makeController(login: LoginItemStatus = .notRegistered, calls: Calls = Calls()) -> (StatusItemMenuController, Calls, FakeLoginItemService) {
        let service = FakeLoginItemService(login)
        let controller = StatusItemMenuController(
            launchAtLogin: LaunchAtLogin(service: service),
            actions: .init(
                about: { calls.about += 1 },
                checkForUpdates: { calls.updates += 1 },
                toggleLaunchAtLogin: { calls.login += 1 },
                removeAllData: { calls.removal += 1 }
            )
        )
        return (controller, calls, service)
    }

    @Test func itemsAndSeparatorsAreInTheAgreedOrder() {
        let (controller, _, _) = makeController()

        let layout = controller.menu.items.map { $0.isSeparatorItem ? "---" : $0.title }

        #expect(layout == [
            "About FokusKerja",
            "Check for Updates…",
            "---",
            "Launch at Login",
            "---",
            "Remove All Data & Hook…",
            "---",
            "Quit FokusKerja",
        ])
    }

    @Test func quitUsesTheStandardCommandQShortcut() throws {
        let (controller, _, _) = makeController()
        let quit = try #require(controller.menu.items.last)

        #expect(quit.keyEquivalent == "q")
        #expect(quit.keyEquivalentModifierMask == .command)
        #expect(quit.action == #selector(NSApplication.terminate(_:)))
        #expect(quit.target === NSApplication.shared)
    }

    @Test(arguments: [
        (LoginItemStatus.notRegistered, NSControl.StateValue.off),
        (.enabled, .on),
        (.requiresApproval, .mixed),
    ])
    func theLaunchAtLoginCheckmarkIsReadFromTheSystemEachTimeTheMenuOpens(status: LoginItemStatus, expected: NSControl.StateValue) throws {
        let (controller, _, service) = makeController(login: .notRegistered)
        let item = try #require(controller.menu.items.first { $0.title == "Launch at Login" })
        #expect(item.state == .off)

        service.status = status   // changed in System Settings while the menu was closed
        // The way AppKit does it when the menu is about to open: through the installed delegate.
        let delegate = try #require(controller.menu.delegate)
        #expect(delegate === controller)
        delegate.menuNeedsUpdate?(controller.menu)

        #expect(item.state == expected)
    }

    @Test func choosingAnItemRunsItsAction() {
        let (controller, calls, _) = makeController()

        for title in ["About FokusKerja", "Check for Updates…", "Launch at Login", "Remove All Data & Hook…"] {
            let item = controller.menu.item(withTitle: title)
            #expect(item != nil, "missing item \(title)")
            // What AppKit does when the user chooses the item.
            if let item, let action = item.action {
                #expect(item.isEnabled)
                #expect(NSApplication.shared.sendAction(action, to: item.target, from: item))
            }
        }

        #expect(calls.about == 1)
        #expect(calls.updates == 1)
        #expect(calls.login == 1)
        #expect(calls.removal == 1)
    }
}

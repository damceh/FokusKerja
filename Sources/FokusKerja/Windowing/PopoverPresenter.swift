import AppKit

/// SwiftUI's `MenuBarExtra` has no "present" API, and its status button ignores programmatic
/// clicks, so the popover panel is positioned under the status item and ordered front directly.
@MainActor
enum PopoverPresenter {
    private static var resignObserver: NSObjectProtocol?

    static func openMenuBarPopover() {
        guard
            let popover = NSApp.windows.first(where: { String(describing: type(of: $0)).hasPrefix("MenuBarExtraWindow") }),
            let anchor = statusItemFrame()
        else { return }

        let area = (NSScreen.screens.first { $0.frame.intersects(anchor) } ?? NSScreen.main)?.visibleFrame
            ?? popover.frame
        let size = popover.frame.size
        let x = min(max(anchor.midX - size.width / 2, area.minX), area.maxX - size.width)
        popover.setFrameTopLeftPoint(NSPoint(x: x, y: anchor.minY - 2))

        NSApp.activate()
        popover.makeKeyAndOrderFront(nil)
        dismissOnResignKey(popover)
    }

    /// SwiftUI only dismisses a popover it presented itself, so a panel shown from here closes
    /// itself the first time it loses key status (click elsewhere, switch apps).
    private static func dismissOnResignKey(_ popover: NSWindow) {
        if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification, object: popover, queue: .main
        ) { _ in
            MainActor.assumeIsolated {
                popover.orderOut(nil)
                if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
                resignObserver = nil
            }
        }
    }

    /// Screen frame of the status item SwiftUI installed for this app.
    private static func statusItemFrame() -> NSRect? {
        for window in NSApp.windows where String(describing: type(of: window)) == "NSStatusBarWindow" {
            if let content = window.contentView, containsStatusButton(content) { return window.frame }
        }
        return nil
    }

    private static func containsStatusButton(_ view: NSView) -> Bool {
        view is NSStatusBarButton || view.subviews.contains(where: containsStatusButton)
    }
}

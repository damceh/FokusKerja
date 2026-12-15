import AppKit
import SwiftUI
import Testing
@testable import FokusKerja

@MainActor
struct PopoverPanelControllerTests {
    private let anchor = NSRect(x: 900, y: 851, width: 32, height: 24)
    private let screen = NSRect(x: 0, y: 0, width: 1440, height: 851)

    init() {
        _ = NSApplication.shared
    }

    private func makeController(animates: Bool = false, dismissesOnResignKey: Bool = true) -> PopoverPanelController {
        let anchor = anchor
        let screen = screen
        return PopoverPanelController(
            animates: animates,
            dismissesOnResignKey: dismissesOnResignKey,
            anchorFrame: { anchor },
            visibleFrame: { _ in screen },
            makeContent: { _ in NSView(frame: NSRect(x: 0, y: 0, width: 380, height: 500)) }
        )
    }

    /// A controller whose status item sits under the pointer, so a global click counts as a
    /// press on the item.
    private func makeControllerWithStatusItemUnderPointer() -> PopoverPanelController {
        let pointer = NSEvent.mouseLocation
        let item = NSRect(x: pointer.x - 10, y: pointer.y - 10, width: 20, height: 20)
        let screen = screen
        return PopoverPanelController(
            animates: false,
            anchorFrame: { item },
            visibleFrame: { _ in screen },
            makeContent: { _ in NSView(frame: NSRect(x: 0, y: 0, width: 380, height: 500)) }
        )
    }

    @Test func theVisibilityFlagFollowsShowAndHide() {
        let visibility = PopoverVisibility()
        let anchor = anchor
        let screen = screen
        let controller = PopoverPanelController(
            animates: false,
            visibility: visibility,
            anchorFrame: { anchor },
            visibleFrame: { _ in screen },
            makeContent: { _ in NSView(frame: NSRect(x: 0, y: 0, width: 380, height: 500)) }
        )
        #expect(visibility.isVisible == false)
        controller.show()
        #expect(visibility.isVisible == true)
        controller.hide()
        #expect(visibility.isVisible == false)
    }

    @Test func aStatusItemPressOpensAndThenClosesThePopover() {
        let controller = makeController()

        controller.handleStatusItemPress(timestamp: 10)
        #expect(controller.isPresented == true)
        controller.handleStatusItemPress(timestamp: 20)
        #expect(controller.isPresented == false)
    }

    @Test func theActionOfAPressThatAlreadyClosedThePopoverDoesNotReopenIt() {
        let controller = makeControllerWithStatusItemUnderPointer()
        controller.show()

        controller.closeForGlobalClick(timestamp: 50)
        #expect(controller.isPresented == false)
        controller.handleStatusItemPress(timestamp: 50.02)

        #expect(controller.isPresented == false)
    }

    @Test func aLaterPressOpensItAgain() {
        let controller = makeControllerWithStatusItemUnderPointer()
        controller.show()
        controller.closeForGlobalClick(timestamp: 50)

        controller.handleStatusItemPress(timestamp: 60)

        #expect(controller.isPresented == true)
        controller.hide()
    }

    @Test func aGlobalClickElsewhereClosesWithoutSwallowingTheNextPress() {
        let controller = makeController()
        controller.show()

        controller.closeForGlobalClick(timestamp: 50)
        controller.handleStatusItemPress(timestamp: 50.02)

        #expect(controller.isPresented == true)
        controller.hide()
    }

    @Test func showPlacesThePanelUnderTheAnchorAndMakesItKey() {
        let controller = makeController()

        controller.show()
        defer { controller.hide() }

        #expect(controller.isPresented == true)
        #expect(controller.isPanelOnScreen == true)
        #expect(controller.panelFrame?.maxY == anchor.minY - PopoverPlacement.anchorGap)
        #expect(controller.panelFrame?.midX == anchor.midX)
    }

    @Test func hideRemovesThePanelAndTheMonitors() {
        let controller = makeController()
        controller.show()
        #expect(controller.isMonitoringDismissal == true)

        controller.hide()

        #expect(controller.isPresented == false)
        #expect(controller.isPanelOnScreen == false)
        #expect(controller.isMonitoringDismissal == false)
    }

    @Test func togglingTwiceReturnsToHidden() {
        let controller = makeController()

        controller.toggle()
        #expect(controller.isPresented == true)
        controller.toggle()

        #expect(controller.isPresented == false)
        #expect(controller.isPanelOnScreen == false)
    }

    @Test func showingAndHidingRepeatedlyNeverLeaksMonitors() {
        let controller = makeController()

        for _ in 0..<5 {
            controller.show()
            controller.show()
            controller.hide()
            controller.hide()
        }

        #expect(controller.isMonitoringDismissal == false)
    }

    @Test func theContentCanResizeThePanelFromItsTopEdge() {
        var report: ((CGFloat) -> Void)?
        let controller = PopoverPanelController(
            animates: false,
            anchorFrame: { anchor },
            visibleFrame: { [screen] _ in screen },
            makeContent: { reportHeight in
                report = reportHeight
                return NSView(frame: NSRect(x: 0, y: 0, width: 380, height: 500))
            }
        )
        controller.show()
        defer { controller.hide() }
        let top = controller.panelFrame?.maxY

        report?(667)

        #expect(controller.panelFrame?.height == 667)
        #expect(controller.panelFrame?.maxY == top)
    }

    /// Posts the notification AppKit sends when the panel stops being key, so the test does not
    /// depend on real window focus.
    @Test(arguments: [true, false])
    func losingKeyClosesThePopoverOnlyWhenAsked(dismissesOnResignKey: Bool) async throws {
        // Cases run in parallel, so each gets an anchor, and so a panel frame, of its own.
        let uniqueAnchor = NSRect(x: dismissesOnResignKey ? 913 : 953, y: 851, width: 32, height: 24)
        let screen = screen
        let controller = PopoverPanelController(
            animates: false,
            dismissesOnResignKey: dismissesOnResignKey,
            anchorFrame: { uniqueAnchor },
            visibleFrame: { _ in screen },
            makeContent: { _ in NSView(frame: NSRect(x: 0, y: 0, width: 380, height: 500)) }
        )
        controller.show()
        defer { controller.hide() }
        let frame = try #require(controller.panelFrame)
        let panel = try #require(NSApp.windows.first { $0 is PopoverPanel && $0.frame == frame })

        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: panel)
        try await Task.sleep(for: .milliseconds(50))

        #expect(controller.isPresented == !dismissesOnResignKey)
    }

    @Test(.timeLimit(.minutes(1)))
    func fadingOutKeepsThePanelUntilTheFadeEnds() async {
        // Losing key would close the popover before the test reaches `hide()`.
        let controller = makeController(animates: true, dismissesOnResignKey: false)
        controller.show()
        await controller.waitForTransition()

        controller.hide()
        #expect(controller.isPresented == false)
        #expect(controller.isPanelOnScreen == true)
        #expect(controller.isMonitoringDismissal == false)

        await controller.waitForTransition()
        #expect(controller.isPanelOnScreen == false)
    }

    @Test(.timeLimit(.minutes(1)))
    func reopeningDuringTheFadeOutKeepsItOpen() async {
        let controller = makeController(animates: true, dismissesOnResignKey: false)
        controller.show()
        await controller.waitForTransition()

        controller.hide()
        controller.show()
        await controller.waitForTransition()
        defer { controller.hide() }

        #expect(controller.isPresented == true)
        #expect(controller.isPanelOnScreen == true)
    }
}

import Foundation
import Testing
@testable import FokusKerja

@Suite("Popover dismissal rule")
struct PopoverDismissalTests {
    private let panel = 10
    private let statusItem = CGRect(x: 891, y: 851, width: 36, height: 24)

    private func dismisses(_ event: PopoverDismissal.Event, statusItemFrame: CGRect? = nil) -> Bool {
        PopoverDismissal.shouldDismiss(event, panelNumber: panel, statusItemFrame: statusItemFrame ?? statusItem)
    }

    @Test func aClickInsideThePopoverStaysOpen() {
        #expect(dismisses(.mouseDown(windowNumber: panel, screenLocation: CGPoint(x: 700, y: 400))) == false)
    }

    @Test(arguments: [
        CGPoint(x: 909, y: 863), CGPoint(x: 892, y: 852), CGPoint(x: 926, y: 874),
    ])
    func aClickOnTheStatusItemIsLeftToItsOwnToggle(location: CGPoint) {
        // The window number is whatever the system reports; only the location identifies the item.
        #expect(dismisses(.mouseDown(windowNumber: 4_294_967_296, screenLocation: location)) == false)
    }

    @Test(arguments: [
        CGPoint(x: 300, y: 400), CGPoint(x: 889, y: 863), CGPoint(x: 909, y: 700), CGPoint(x: 1000, y: 863),
    ])
    func aClickAnywhereElseCloses(location: CGPoint) {
        #expect(dismisses(.mouseDown(windowNumber: 30, screenLocation: location)) == true)
    }

    @Test func withoutAStatusItemFrameEveryOutsideClickCloses() {
        let result = PopoverDismissal.shouldDismiss(
            .mouseDown(windowNumber: 30, screenLocation: CGPoint(x: 909, y: 863)),
            panelNumber: panel,
            statusItemFrame: nil
        )
        #expect(result == true)
    }

    @Test func escapeInThePopoverCloses() {
        #expect(dismisses(.keyDown(keyCode: PopoverDismissal.escapeKeyCode, windowNumber: panel)) == true)
    }

    @Test(arguments: [0, 36, 49, 12])
    func otherKeysNeverClose(keyCode: UInt16) {
        #expect(dismisses(.keyDown(keyCode: keyCode, windowNumber: panel)) == false)
    }

    @Test func escapeInAnotherWindowIsNotOurs() {
        #expect(dismisses(.keyDown(keyCode: PopoverDismissal.escapeKeyCode, windowNumber: 30)) == false)
    }

    @Test(arguments: [(100.0, 100.0), (100.0, 100.1), (100.4, 100.0)])
    func aPressAndItsReleaseAreTheSameClick(first: TimeInterval, second: TimeInterval) {
        #expect(PopoverDismissal.isSameClick(first, second) == true)
    }

    @Test(arguments: [(100.0, 100.7), (100.0, 101.0), (200.0, 100.0)])
    func pressesFarApartAreDifferentClicks(first: TimeInterval, second: TimeInterval) {
        #expect(PopoverDismissal.isSameClick(first, second) == false)
    }
}

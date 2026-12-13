import Foundation

/// Which events close the popover.
///
/// A click on the status item is not a dismissal for in-app events: the item's own action toggles
/// the popover. The item is recognized by where the pointer is, not by which window the event
/// names (the system reports an unrelated window number for it).
enum PopoverDismissal {
    static let escapeKeyCode: UInt16 = 53

    enum Event {
        /// `screenLocation` is in screen coordinates, like the status item's frame.
        case mouseDown(windowNumber: Int, screenLocation: CGPoint)
        case keyDown(keyCode: UInt16, windowNumber: Int)
    }

    static func shouldDismiss(_ event: Event, panelNumber: Int, statusItemFrame: CGRect?) -> Bool {
        switch event {
        case .mouseDown(let windowNumber, let screenLocation):
            guard windowNumber != panelNumber else { return false }
            return !(statusItemFrame?.contains(screenLocation) ?? false)
        case .keyDown(let keyCode, let windowNumber):
            return keyCode == escapeKeyCode && windowNumber == panelNumber
        }
    }

    /// A press and the release that follows it are the same physical click: the press arrives as
    /// a global event, the release as the status item's action.
    static func isSameClick(_ first: TimeInterval, _ second: TimeInterval) -> Bool {
        abs(first - second) < 0.6
    }
}

import AppKit

/// Which events close the popover.
///
/// A click on the status item is not a dismissal for in-app events: the item's own action toggles
/// the popover. The item is recognized by where the pointer is, not by which window the event
/// names (the system reports an unrelated window number for it).
enum PopoverDismissal {
    static let escapeKeyCode: UInt16 = 53

    enum Event: Equatable {
        /// `screenLocation` is in screen coordinates, like the status item's frame.
        case mouseDown(windowNumber: Int, screenLocation: CGPoint)
        case keyDown(keyCode: UInt16, windowNumber: Int)
    }

    /// Translates a monitored event. `keyCode` is read only for key events: it raises on any other
    /// event type, and AppKit silently drops an event whose monitor raised.
    static func event(from event: NSEvent, screenLocation: CGPoint) -> Event? {
        switch event.type {
        case .keyDown:
            return .keyDown(keyCode: event.keyCode, windowNumber: event.windowNumber)
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            return .mouseDown(windowNumber: event.windowNumber, screenLocation: screenLocation)
        default:
            return nil
        }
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

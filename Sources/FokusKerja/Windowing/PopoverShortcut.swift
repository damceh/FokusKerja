import AppKit

/// The keyboard shortcuts that work while the popover is the key window.
///
/// Space has no modifier, so it must never reach the engine while the user is typing in the task
/// field; `isEditingText` gates it. The other two use ⌘ and work everywhere in the popover.
enum PopoverShortcut: Equatable {
    case startPause
    case backToFocus
    case togglePill

    private static let spaceKeyCode: UInt16 = 49
    private static let returnKeyCodes: Set<UInt16> = [36, 76]   // Return, keypad Enter
    private static let pKeyCode: UInt16 = 35
    /// Flags that say nothing about which shortcut the user meant.
    private static let ignoredFlags: NSEvent.ModifierFlags = [.capsLock, .numericPad, .function]

    init?(keyCode: UInt16, modifiers: NSEvent.ModifierFlags, isEditingText: Bool) {
        let flags = modifiers.intersection(.deviceIndependentFlagsMask).subtracting(Self.ignoredFlags)
        switch (keyCode, flags) {
        case (Self.spaceKeyCode, []) where !isEditingText:
            self = .startPause
        case (let code, .command) where Self.returnKeyCodes.contains(code):
            self = .backToFocus
        case (Self.pKeyCode, .command):
            self = .togglePill
        default:
            return nil
        }
    }

    /// Reads `keyCode` only for key events: it raises on any other event type, and AppKit silently
    /// drops an event whose monitor raised.
    init?(event: NSEvent, isEditingText: Bool) {
        guard event.type == .keyDown else { return nil }
        self.init(keyCode: event.keyCode, modifiers: event.modifierFlags, isEditingText: isEditingText)
    }

    /// Runs the shortcut. Returns `true` when the key press is consumed, which includes a shortcut
    /// that has nothing to do right now, so it does not fall through and beep.
    @MainActor
    func perform(on engine: TimerEngine, togglePill: () -> Void) -> Bool {
        switch self {
        case .startPause:
            guard !engine.isOvertime else { return true }
            if engine.isRunning { engine.pause() } else { engine.start() }
        case .backToFocus:
            if engine.isOvertime { engine.returnToFocus() }
        case .togglePill:
            togglePill()
        }
        return true
    }
}

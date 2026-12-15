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
    private static let ansiPKeyCode: UInt16 = 35
    /// Flags that say nothing about which shortcut the user meant.
    private static let ignoredFlags: NSEvent.ModifierFlags = [.capsLock, .numericPad, .function]

    /// - Parameter characters: what the key types with modifiers ignored. ⌘P follows the letter the
    ///   user's layout puts on the key, not the key's position, so it works on Dvorak and the like.
    init?(keyCode: UInt16, characters: String?, modifiers: NSEvent.ModifierFlags, isEditingText: Bool) {
        let flags = modifiers.intersection(.deviceIndependentFlagsMask).subtracting(Self.ignoredFlags)
        switch (keyCode, flags) {
        case (Self.spaceKeyCode, []) where !isEditingText:
            self = .startPause
        case (let code, .command) where Self.returnKeyCodes.contains(code):
            self = .backToFocus
        case (let code, .command) where Self.isLetterP(characters: characters, keyCode: code):
            self = .togglePill
        default:
            return nil
        }
    }

    private static func isLetterP(characters: String?, keyCode: UInt16) -> Bool {
        guard let characters, let first = characters.first else { return keyCode == ansiPKeyCode }
        if first.isASCII { return characters.lowercased() == "p" }
        // A layout without Latin letters (Cyrillic, Greek, ...): fall back to the key position.
        return keyCode == ansiPKeyCode
    }

    /// Reads `keyCode` only for key events: it raises on any other event type, and AppKit silently
    /// drops an event whose monitor raised.
    init?(event: NSEvent, isEditingText: Bool) {
        guard event.type == .keyDown else { return nil }
        self.init(
            keyCode: event.keyCode,
            characters: event.charactersIgnoringModifiers,
            modifiers: event.modifierFlags,
            isEditingText: isEditingText
        )
    }

    /// Looks for a shortcut in `event` and runs it. Returns `true` when the key press is consumed.
    ///
    /// A held key sends auto-repeat key-downs. They are consumed without acting, so holding Space
    /// does not flip the timer several times a second, and nothing beeps.
    @MainActor
    static func handle(_ event: NSEvent, isEditingText: Bool, run: (PopoverShortcut) -> Bool) -> Bool {
        guard let shortcut = PopoverShortcut(event: event, isEditingText: isEditingText) else { return false }
        if event.isARepeat { return true }
        return run(shortcut)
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

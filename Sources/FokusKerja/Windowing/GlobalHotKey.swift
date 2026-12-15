import Carbon.HIToolbox
import os

/// A key plus modifiers, in the terms Carbon's hot key API uses.
struct KeyCombo: Equatable, Sendable {
    let keyCode: UInt32
    let carbonModifiers: UInt32

    /// ⌃⌥F toggles the popover from anywhere.
    static let togglePopover = KeyCombo(keyCode: UInt32(kVK_ANSI_F), carbonModifiers: UInt32(controlKey | optionKey))

    /// For menus and tooltips, for example `⌃⌥F`.
    var display: String {
        var text = ""
        if carbonModifiers & UInt32(controlKey) != 0 { text += "⌃" }
        if carbonModifiers & UInt32(optionKey) != 0 { text += "⌥" }
        if carbonModifiers & UInt32(shiftKey) != 0 { text += "⇧" }
        if carbonModifiers & UInt32(cmdKey) != 0 { text += "⌘" }
        return text + (keyCode == UInt32(kVK_ANSI_F) ? "F" : "?")
    }
}

/// Registers one system-wide shortcut. Behind a protocol so tests never touch the real thing.
@MainActor
protocol HotKeyBackend: AnyObject {
    /// `false` when the system refuses, for example because another app owns the combination.
    func register(_ combo: KeyCombo, onPress: @escaping @MainActor () -> Void) -> Bool
    func unregister()
}

/// A global shortcut that works while FokusKerja is in the background. It needs no Accessibility
/// permission: Carbon's `RegisterEventHotKey` only reports the one combination that was registered.
/// If the combination is taken, the app carries on without it.
@MainActor
final class GlobalHotKey {
    private static let logger = Logger(subsystem: "com.fokuskerja.macos", category: "hotkey")

    private let backend: any HotKeyBackend
    private(set) var isRegistered: Bool

    init(combo: KeyCombo, backend: any HotKeyBackend = CarbonHotKeyBackend(), onPress: @escaping @MainActor () -> Void) {
        self.backend = backend
        isRegistered = backend.register(combo, onPress: onPress)
        if isRegistered {
            Self.logger.info("Global shortcut \(combo.display, privacy: .public) registered")
        } else {
            Self.logger.error("Global shortcut \(combo.display, privacy: .public) is unavailable; another app may own it")
        }
    }

    isolated deinit {
        backend.unregister()
    }
}

@MainActor
final class CarbonHotKeyBackend: HotKeyBackend {
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private var onPress: (@MainActor () -> Void)?

    func register(_ combo: KeyCombo, onPress: @escaping @MainActor () -> Void) -> Bool {
        unregister()
        self.onPress = onPress

        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let userData = Unmanaged.passUnretained(self).toOpaque()
        let installed = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return OSStatus(eventNotHandledErr) }
                let backend = Unmanaged<CarbonHotKeyBackend>.fromOpaque(userData).takeUnretainedValue()
                // Carbon delivers application events on the main thread.
                MainActor.assumeIsolated { backend.onPress?() }
                return noErr
            },
            1, &spec, userData, &handlerRef
        )
        guard installed == noErr else {
            unregister()
            return false
        }

        let id = EventHotKeyID(signature: OSType(0x464B_4A41), id: 1)   // 'FKJA'
        let registered = RegisterEventHotKey(
            combo.keyCode, combo.carbonModifiers, id, GetApplicationEventTarget(), 0, &hotKeyRef
        )
        guard registered == noErr else {
            unregister()
            return false
        }
        return true
    }

    func unregister() {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        if let handlerRef { RemoveEventHandler(handlerRef) }
        hotKeyRef = nil
        handlerRef = nil
        onPress = nil
    }

    isolated deinit { unregister() }
}

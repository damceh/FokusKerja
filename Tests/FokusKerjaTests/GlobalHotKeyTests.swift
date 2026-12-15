import Testing
@testable import FokusKerja

@MainActor
private final class FakeHotKeyBackend: HotKeyBackend {
    var canRegister = true
    private(set) var registered: [KeyCombo] = []
    private(set) var unregisterCalls = 0
    private var press: (@MainActor () -> Void)?

    func register(_ combo: KeyCombo, onPress: @escaping @MainActor () -> Void) -> Bool {
        guard canRegister else { return false }
        registered.append(combo)
        press = onPress
        return true
    }

    func unregister() { unregisterCalls += 1; press = nil }
    func simulatePress() { press?() }
}

@MainActor
struct GlobalHotKeyTests {
    @Test func theDefaultShortcutIsControlOptionF() {
        // kVK_ANSI_F = 3; controlKey = 0x1000, optionKey = 0x0800.
        #expect(KeyCombo.togglePopover == KeyCombo(keyCode: 3, carbonModifiers: 0x1000 | 0x0800))
        #expect(KeyCombo.togglePopover.display == "⌃⌥F")
    }

    @Test func registersTheComboAndRunsTheActionOnEveryPress() {
        let backend = FakeHotKeyBackend()
        var presses = 0
        let hotKey = GlobalHotKey(combo: .togglePopover, backend: backend) { presses += 1 }

        #expect(hotKey.isRegistered)
        #expect(backend.registered == [.togglePopover])

        backend.simulatePress()
        backend.simulatePress()
        #expect(presses == 2)
    }

    @Test func aShortcutAnotherAppAlreadyOwnsIsReportedNotFatal() {
        let backend = FakeHotKeyBackend()
        backend.canRegister = false

        let hotKey = GlobalHotKey(combo: .togglePopover, backend: backend) {}

        #expect(hotKey.isRegistered == false)
    }

    @Test func releasingItUnregistersTheShortcut() {
        let backend = FakeHotKeyBackend()
        var hotKey: GlobalHotKey? = GlobalHotKey(combo: .togglePopover, backend: backend) {}
        #expect(hotKey?.isRegistered == true)

        hotKey = nil

        #expect(backend.unregisterCalls == 1)
    }
}

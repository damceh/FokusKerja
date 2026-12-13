import AppKit
import Observation

/// Owns the menu bar item: the Hero Focus Ring glyph plus a live countdown, a click that toggles
/// the popover, and a right-click menu with Quit.
@MainActor
final class StatusItemController: NSObject {
    private let statusItem: NSStatusItem
    private let engine: TimerEngine
    private let onPress: (_ timestamp: TimeInterval) -> Void
    private let menu = NSMenu()

    init(engine: TimerEngine, onPress: @escaping (_ timestamp: TimeInterval) -> Void) {
        self.engine = engine
        self.onPress = onPress
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        super.init()
        configureButton()
        configureMenu()
    }

    isolated deinit {
        NSStatusBar.system.removeStatusItem(statusItem)
    }

    /// Screen frame of the status item, or `nil` while it is not on screen.
    var anchorFrame: NSRect? {
        guard let button = statusItem.button, let window = button.window else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }

    /// Renders now, then again after every engine change that affects the item.
    func start() {
        track()
    }

    // MARK: Rendering

    private func track() {
        withObservationTracking {
            render()
        } onChange: { [weak self] in
            // `onChange` runs before the new value lands; render on the next main-actor turn.
            Task { @MainActor in self?.track() }
        }
    }

    private func render() {
        guard let button = statusItem.button else { return }
        let presentation = MenuBarPresentation(engine: engine)
        button.image = FocusRingGlyph.image(for: presentation.glyph)
        button.title = presentation.title ?? ""
        button.alphaValue = presentation.isPaused ? 0.55 : 1
        button.setAccessibilityLabel(presentation.title.map { "FokusKerja, \($0)" } ?? "FokusKerja")
    }

    private func configureButton() {
        guard let button = statusItem.button else { return }
        button.imagePosition = .imageLeading
        button.imageHugsTitle = true
        button.font = .monospacedDigitSystemFont(ofSize: NSFont.menuBarFont(ofSize: 0).pointSize, weight: .regular)
        button.target = self
        button.action = #selector(handleClick(_:))
        // On release, like a normal button. Acting on press runs the action inside the button's
        // mouse-tracking loop, which starves the popover of events until that loop ends.
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func configureMenu() {
        let quit = NSMenuItem(title: "Quit FokusKerja", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
    }

    // MARK: Clicks

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let isContextClick = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        guard isContextClick else {
            onPress(event?.timestamp ?? ProcessInfo.processInfo.systemUptime)
            return
        }
        statusItem.menu = menu
        sender.performClick(nil)
        statusItem.menu = nil
    }
}

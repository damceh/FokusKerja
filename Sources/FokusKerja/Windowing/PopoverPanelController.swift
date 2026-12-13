import AppKit

/// Shows and hides the menu bar popover in its own panel: positions it under the status item,
/// fades it in and out, resizes it from the top edge, and closes it on Esc, on a click outside,
/// or when it stops being the key window.
@MainActor
final class PopoverPanelController {
    typealias ContentFactory = (_ reportWindowHeight: @escaping (CGFloat) -> Void) -> NSView

    /// Logical state: `true` from the moment `show()` is called until `hide()` is.
    private(set) var isPresented = false

    private let animates: Bool
    private let anchorFrame: @MainActor () -> NSRect?
    private let visibleFrame: @MainActor (NSRect) -> NSRect
    private let makeContent: ContentFactory

    private var panel: PopoverPanel?
    private var windowHeight = Graphite.popoverSize.height
    private var transition: Task<Void, Never>?
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var resignObserver: NSObjectProtocol?
    private var closedByStatusPressAt: TimeInterval?

    init(
        animates: Bool = true,
        anchorFrame: @escaping @MainActor () -> NSRect?,
        visibleFrame: @escaping @MainActor (NSRect) -> NSRect = PopoverPanelController.screenVisibleFrame,
        makeContent: @escaping ContentFactory
    ) {
        self.animates = animates
        self.anchorFrame = anchorFrame
        self.visibleFrame = visibleFrame
        self.makeContent = makeContent
    }

    isolated deinit {
        transition?.cancel()
        removeDismissal()
        panel?.orderOut(nil)
    }

    /// Whether the panel is actually on screen (it stays on screen while fading out).
    var isPanelOnScreen: Bool { panel?.isVisible ?? false }
    var isPanelKey: Bool { panel?.isKeyWindow ?? false }
    var panelFrame: NSRect? { panel?.frame }
    /// Whether the event monitors that close the popover are installed.
    var isMonitoringDismissal: Bool { globalMonitor != nil || localMonitor != nil || resignObserver != nil }

    /// Waits for the current fade to finish. Tests use this instead of sleeping.
    func waitForTransition() async {
        await transition?.value
    }

    // MARK: Visibility

    func toggle() {
        isPresented ? hide() : show()
    }

    /// The status item's action, fired on release. A press on the item while the popover is open
    /// reaches the app as a global click first, and that already closed it; the action of the
    /// same physical click must not toggle it open again.
    func handleStatusItemPress(timestamp: TimeInterval) {
        if let closedByStatusPressAt, PopoverDismissal.isSameClick(timestamp, closedByStatusPressAt) { return }
        toggle()
    }

    /// A mouse press outside the app. Closes the popover; remembers the press if it landed on
    /// the status item so `handleStatusItemPress` can recognize its duplicate.
    func closeForGlobalClick(timestamp: TimeInterval) {
        if let anchor = anchorFrame(), anchor.contains(NSEvent.mouseLocation) {
            closedByStatusPressAt = timestamp
        }
        hide()
    }

    func show() {
        guard !isPresented else { return }
        isPresented = true
        transition?.cancel()

        let panel = makePanelIfNeeded()
        position(panel)
        let fades = animates
        if fades, !panel.isVisible { panel.alphaValue = 0 }
        panel.makeKeyAndOrderFront(nil)
        installDismissal(for: panel)

        guard fades else {
            panel.alphaValue = 1
            return
        }
        transition = Task {
            await WindowFade.fade(panel, to: 1, duration: SpringCurves.windowFadeInDuration, timing: .easeOut)
        }
    }

    func hide() {
        guard isPresented else { return }
        isPresented = false
        transition?.cancel()
        removeDismissal()

        guard let panel, panel.isVisible else { return }
        guard animates else {
            panel.orderOut(nil)
            return
        }
        transition = Task {
            await WindowFade.fade(panel, to: 0, duration: SpringCurves.windowFadeOutDuration, timing: .easeIn)
            guard !Task.isCancelled else { return }
            panel.orderOut(nil)
            panel.alphaValue = 1
        }
    }

    // MARK: Panel

    private func makePanelIfNeeded() -> PopoverPanel {
        if let panel { return panel }
        let size = CGSize(width: Graphite.popoverSize.width, height: windowHeight)
        let panel = PopoverPanel(contentRect: NSRect(origin: .zero, size: size))
        let content = makeContent { [weak self] height in self?.setWindowHeight(height) }
        panel.contentView = content
        self.panel = panel
        return panel
    }

    private func position(_ panel: PopoverPanel) {
        guard let anchor = anchorFrame() else { return }
        let size = CGSize(width: panel.frame.width, height: windowHeight)
        panel.setFrame(
            PopoverPlacement.frame(size: size, anchor: anchor, visibleFrame: visibleFrame(anchor)),
            display: false
        )
    }

    /// Resizes the panel with its top edge fixed.
    private func setWindowHeight(_ height: CGFloat) {
        guard height != windowHeight else { return }
        windowHeight = height
        guard let panel else { return }
        panel.setFrame(PopoverPlacement.resized(panel.frame, toHeight: height), display: true)
    }

    static func screenVisibleFrame(for anchor: NSRect) -> NSRect {
        let center = CGPoint(x: anchor.midX, y: anchor.midY)
        let screen = NSScreen.screens.first { $0.frame.contains(center) } ?? NSScreen.main
        return screen?.visibleFrame ?? anchor.insetBy(dx: -720, dy: -450)
    }

    // MARK: Dismissal

    private func installDismissal(for panel: PopoverPanel) {
        removeDismissal()

        globalMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        ) { [weak self] event in
            let timestamp = event.timestamp
            MainActor.assumeIsolated { self?.closeForGlobalClick(timestamp: timestamp) }
        }

        localMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown]
        ) { [weak self] event in
            guard let self else { return event }
            // `keyCode` raises on mouse events, and AppKit drops an event whose monitor raised.
            let isKeyDown = event.type == .keyDown
            let keyCode = isKeyDown ? event.keyCode : 0
            let windowNumber = event.windowNumber
            let swallow = MainActor.assumeIsolated {
                self.handle(
                    isKeyDown
                        ? .keyDown(keyCode: keyCode, windowNumber: windowNumber)
                        : .mouseDown(windowNumber: windowNumber, screenLocation: NSEvent.mouseLocation)
                )
            }
            return swallow ? nil : event
        }

        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification, object: panel, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.hide() }
        }
    }

    /// Returns `true` when the event was an Esc that closed the popover and must not travel on.
    private func handle(_ event: PopoverDismissal.Event) -> Bool {
        guard let panel else { return false }
        let dismiss = PopoverDismissal.shouldDismiss(
            event,
            panelNumber: panel.windowNumber,
            statusItemFrame: anchorFrame()
        )
        guard dismiss else { return false }
        hide()
        if case .keyDown = event { return true }
        return false
    }

    private func removeDismissal() {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
        globalMonitor = nil
        localMonitor = nil
        resignObserver = nil
    }
}

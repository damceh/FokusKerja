import AppKit
import Observation
import SwiftUI

/// Owns the floating pill panel: builds it lazily, toggles visibility, and remembers where
/// the user dragged it. The default spot is the top-right corner of the active screen.
@MainActor
@Observable
final class FloatingPanelController {
    static let originDefaultsKey = "com.fokuskerja.macos.pill.origin.v1"
    static let screenMargin: CGFloat = 16

    private(set) var isPillVisible = false
    /// Called by `expand()` after the pill hides; the app uses it to bring the popover back.
    @ObservationIgnored var onExpand: () -> Void

    @ObservationIgnored private let engine: TimerEngine
    @ObservationIgnored private let agentObserver: AgentObserver
    @ObservationIgnored private let agentSettings: AgentSettings
    @ObservationIgnored private let agentNudges: AgentNudgeModel
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let animates: Bool
    @ObservationIgnored private let entrance = PillEntranceModel()
    @ObservationIgnored private var panel: FloatingPillPanel?
    @ObservationIgnored private var moveObserver: NSObjectProtocol?
    @ObservationIgnored private var dragAnchor: (mouse: NSPoint, origin: NSPoint)?
    @ObservationIgnored private var transition: Task<Void, Never>?

    init(
        engine: TimerEngine,
        agentObserver: AgentObserver,
        agentSettings: AgentSettings,
        agentNudges: AgentNudgeModel,
        defaults: UserDefaults = .standard,
        animates: Bool = true,
        onExpand: @escaping () -> Void = {}
    ) {
        self.engine = engine
        self.agentObserver = agentObserver
        self.agentSettings = agentSettings
        self.agentNudges = agentNudges
        self.defaults = defaults
        self.animates = animates
        self.onExpand = onExpand
    }

    isolated deinit {
        transition?.cancel()
        if let moveObserver { NotificationCenter.default.removeObserver(moveObserver) }
        panel?.orderOut(nil)
    }

    /// Whether the panel is actually on screen (it stays on screen while fading out).
    var isPanelOnScreen: Bool { panel?.isVisible ?? false }

    /// Waits for the current fade to finish. Tests use this instead of sleeping.
    func waitForTransition() async {
        await transition?.value
    }

    // MARK: Visibility

    func toggle() {
        setVisible(!isPillVisible)
    }

    func setVisible(_ visible: Bool) {
        guard visible != isPillVisible else { return }
        isPillVisible = visible
        transition?.cancel()
        if visible {
            present()
        } else {
            dismiss()
        }
    }

    /// Fades the pill in while its content settles from a slightly smaller, higher position.
    private func present() {
        let panel = makePanelIfNeeded()
        guard animates else {
            entrance.isPresented = true
            panel.alphaValue = 1
            panel.orderFrontRegardless()
            return
        }
        if !panel.isVisible {
            panel.alphaValue = 0
            entrance.isPresented = false
        }
        panel.orderFrontRegardless()
        panel.displayIfNeeded()
        withAnimation(SpringCurves.resolved(SpringCurves.stateChange, reduceMotion: WindowFade.prefersReducedMotion)) {
            entrance.isPresented = true
        }
        transition = Task {
            await WindowFade.fade(panel, to: 1, duration: SpringCurves.windowFadeInDuration, timing: .easeOut)
        }
    }

    private func dismiss() {
        guard let panel, panel.isVisible else { return }
        guard animates else {
            entrance.isPresented = false
            panel.orderOut(nil)
            return
        }
        withAnimation(SpringCurves.resolved(SpringCurves.stateChange, reduceMotion: WindowFade.prefersReducedMotion)) {
            entrance.isPresented = false
        }
        transition = Task {
            await WindowFade.fade(panel, to: 0, duration: SpringCurves.windowFadeOutDuration, timing: .easeIn)
            guard !Task.isCancelled else { return }
            panel.orderOut(nil)
            panel.alphaValue = 1
        }
    }

    /// Hides the pill and brings the popover back.
    func expand() {
        setVisible(false)
        onExpand()
    }

    // MARK: Panel

    private func makePanelIfNeeded() -> FloatingPillPanel {
        if let panel { return panel }

        let size = Graphite.pillSize
        let origin = restoredOrigin(size: size) ?? defaultOrigin(size: size)
        let panel = FloatingPillPanel(contentRect: NSRect(origin: origin, size: size))
        let rootView = FloatingPillView(
            entrance: entrance,
            onExpand: { [weak self] in self?.expand() },
            onDragChanged: { [weak self] in self?.continueDrag() },
            onDragEnded: { [weak self] in self?.dragAnchor = nil }
        )
        .environment(engine)
        .environment(agentObserver)
        .environment(agentSettings)
        .environment(agentNudges)
        panel.contentView = NSHostingView(rootView: rootView)
        self.panel = panel

        moveObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification, object: panel, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.persistOrigin() }
        }
        return panel
    }

    // MARK: Dragging

    /// `NSHostingView` renders into private subviews that never start a background window
    /// drag, so the pill moves itself: the panel follows the pointer's screen position.
    private func continueDrag() {
        guard let panel else { return }
        let mouse = NSEvent.mouseLocation
        let anchor = dragAnchor ?? (mouse: mouse, origin: panel.frame.origin)
        dragAnchor = anchor
        panel.setFrameOrigin(NSPoint(
            x: anchor.origin.x + mouse.x - anchor.mouse.x,
            y: anchor.origin.y + mouse.y - anchor.mouse.y
        ))
    }

    // MARK: Position

    private func defaultOrigin(size: CGSize) -> NSPoint {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return .zero }
        let area = screen.visibleFrame
        return NSPoint(
            x: area.maxX - size.width - Self.screenMargin,
            y: area.maxY - size.height - Self.screenMargin
        )
    }

    /// The saved origin, if it still lands on a connected screen.
    private func restoredOrigin(size: CGSize) -> NSPoint? {
        guard
            let saved = defaults.dictionary(forKey: Self.originDefaultsKey) as? [String: Double],
            let x = saved["x"], let y = saved["y"]
        else { return nil }
        let frame = NSRect(origin: NSPoint(x: x, y: y), size: size)
        guard NSScreen.screens.contains(where: { $0.visibleFrame.intersects(frame) }) else { return nil }
        return frame.origin
    }

    private func persistOrigin() {
        guard let origin = panel?.frame.origin else { return }
        defaults.set(["x": Double(origin.x), "y": Double(origin.y)], forKey: Self.originDefaultsKey)
    }
}

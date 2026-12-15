import AppKit
import SwiftUI

/// Owns the long-lived objects shared by the menu bar item, the popover and the floating pill,
/// and coordinates moving between the popover and the pill.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let feedback: FeedbackService
    let engine: TimerEngine
    let pillController: FloatingPanelController
    /// Watches omp and Claude Code. Observes nothing until an Agent is enabled.
    let agentObserver: AgentObserver
    let agentSettings: AgentSettings
    let agentNudges = AgentNudgeModel()
    let claudeHookStatus = ClaudeHookStatus()
    private var agentNudger: AgentNudger?
    let popoverVisibility = PopoverVisibility()

    private var statusItemController: StatusItemController?
    private var popoverController: PopoverPanelController?

    override init() {
        let feedback = FeedbackService()
        let engine = TimerEngine(feedback: feedback)
        self.feedback = feedback
        self.engine = engine
        let observer = AgentObserver(source: FileSystemSessionSource(), hooks: FileSystemHookEventSource())
        let settings = AgentSettings(observer: observer)
        self.agentObserver = observer
        self.agentSettings = settings
        self.pillController = FloatingPanelController(
            engine: engine,
            agentObserver: observer,
            agentSettings: settings,
            agentNudges: agentNudges
        )
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let statusItem = StatusItemController(engine: engine) { [weak self] timestamp in
            self?.popoverController?.handleStatusItemPress(timestamp: timestamp)
        }
        let popover = PopoverPanelController(
            visibility: popoverVisibility,
            anchorFrame: { statusItem.anchorFrame },
            makeContent: { [weak self] reportWindowHeight in
                self?.makePopoverContent(reportWindowHeight: reportWindowHeight) ?? NSView()
            }
        )
        pillController.onExpand = { [weak popover] in popover?.show() }

        let nudger = AgentNudger(engine: engine, feedback: feedback, model: agentNudges)
        agentObserver.onTransition = { kind, old, new in nudger.handle(kind: kind, old: old, new: new) }

        statusItemController = statusItem
        popoverController = popover
        agentNudger = nudger
        statusItem.start()
        feedback.prepare()
        Task { await claudeHookStatus.refreshScriptAtLaunch() }
    }

    // MARK: Popover and pill

    private func makePopoverContent(reportWindowHeight: @escaping (CGFloat) -> Void) -> NSView {
        let root = PopoverHostView(
            pill: pillController,
            onTogglePill: { [weak self] in self?.togglePill() },
            onWindowHeightChange: reportWindowHeight
        )
        .environment(engine)
        .environment(agentObserver)
        .environment(agentSettings)
        .environment(claudeHookStatus)
        .environment(agentNudges)
        .environment(popoverVisibility)
        let hosting = NSHostingView(rootView: root)
        // The panel is sized explicitly; the hosting view must not impose its own limits.
        hosting.sizingOptions = []
        return hosting
    }

    /// Entering the pill closes the popover; leaving it (from the popover) keeps the popover open.
    private func togglePill() {
        if pillController.isPillVisible {
            pillController.setVisible(false)
        } else {
            pillController.setVisible(true)
            popoverController?.hide()
        }
    }
}

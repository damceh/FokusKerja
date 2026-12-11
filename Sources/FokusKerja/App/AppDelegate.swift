import AppKit

/// Owns the long-lived objects shared by the menu bar popover and the floating pill.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let feedback: FeedbackService
    let engine: TimerEngine
    let pillController: FloatingPanelController

    override init() {
        let feedback = FeedbackService()
        let engine = TimerEngine(feedback: feedback)
        self.feedback = feedback
        self.engine = engine
        self.pillController = FloatingPanelController(
            engine: engine,
            onExpand: { PopoverPresenter.openMenuBarPopover() }
        )
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        feedback.prepare()
    }
}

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
    private var statusMenuController: StatusItemMenuController?
    private var popoverController: PopoverPanelController?
    private let launchAtLogin = LaunchAtLogin()
    private var removeAllDataFlow: RemoveAllDataFlow?
    let notificationPermission = NotificationPermission()
    private var globalHotKey: GlobalHotKey?
    private var activationObserver: NSObjectProtocol?
    private var isCheckingForUpdates = false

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
        let menuController = StatusItemMenuController(
            launchAtLogin: launchAtLogin,
            actions: .init(
                about: { AppDialogs.showAbout() },
                checkForUpdates: { [weak self] in self?.checkForUpdates() },
                toggleLaunchAtLogin: { [weak self] in self?.toggleLaunchAtLogin() },
                removeAllData: { [weak self] in self?.removeAllDataFlow?.start() }
            )
        )
        let statusItem = StatusItemController(engine: engine, menu: menuController.menu) { [weak self] timestamp in
            self?.popoverController?.handleStatusItemPress(timestamp: timestamp)
        }
        let popover = PopoverPanelController(
            visibility: popoverVisibility,
            anchorFrame: { statusItem.anchorFrame },
            shortcutHandler: { [weak self] shortcut in
                guard let self else { return false }
                return shortcut.perform(on: engine, togglePill: { self.togglePill() })
            },
            makeContent: { [weak self] reportWindowHeight in
                self?.makePopoverContent(reportWindowHeight: reportWindowHeight) ?? NSView()
            }
        )
        pillController.onExpand = { [weak popover] in popover?.show() }

        let nudger = AgentNudger(engine: engine, feedback: feedback, model: agentNudges)
        agentObserver.onTransition = { kind, old, new in nudger.handle(kind: kind, old: old, new: new) }

        removeAllDataFlow = RemoveAllDataFlow(
            hookStatus: claudeHookStatus,
            prompts: SystemRemovalPrompts(),
            erase: { AppDataEraser().erase() },
            sweepPreferences: { AppDataEraser().removePreferences() },
            showHookRemoval: { [weak popover] in popover?.show() },
            // Straight out: nothing may write the erased state back, and no tick can run between
            // the erase and the exit.
            quit: { exit(0) }
        )

        statusItemController = statusItem
        statusMenuController = menuController
        popoverController = popover
        agentNudger = nudger
        statusItem.start()
        // No permission prompt at launch: it is asked the first time a session starts, when the
        // user can see why (`TimerEngine.start`).

        // The permission prompt takes the app out of focus; look again when it comes back.
        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in await self?.notificationPermission.refresh() }
        }

        globalHotKey = GlobalHotKey(combo: .togglePopover) { [weak self] in
            self?.popoverController?.toggle()
        }
        Task { await claudeHookStatus.refreshScriptAtLaunch() }
    }

    // MARK: Status item menu

    /// One request to GitHub, only when the user asks, and never two at once.
    private func checkForUpdates() {
        guard !isCheckingForUpdates else { return }
        isCheckingForUpdates = true
        let current = AppVersion.current ?? AppVersion("0.0.0")!
        Task { @MainActor [weak self] in
            let outcome = await UpdateChecker(current: current).check()
            self?.isCheckingForUpdates = false
            AppDialogs.show(UpdateAlertContent(outcome: outcome, current: current))
        }
    }

    private func toggleLaunchAtLogin() {
        switch launchAtLogin.toggle() {
        case .changed: break
        case .needsApproval: AppDialogs.showLoginItemNeedsApproval()
        case .failed: AppDialogs.showLoginItemFailed()
        }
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
        .environment(notificationPermission)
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

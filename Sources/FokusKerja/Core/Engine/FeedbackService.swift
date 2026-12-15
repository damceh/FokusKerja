import AppKit
import UserNotifications
import os

/// Plays a subtle system sound and posts a local notification, once per event.
/// Notifications are skipped when permission is denied or the process is not an app bundle
/// (e.g. a bare `swift run` binary, where `UNUserNotificationCenter` is unavailable).
@MainActor
class FeedbackService: NSObject, UNUserNotificationCenterDelegate {
    private let logger = Logger(subsystem: "com.fokuskerja.macos", category: "feedback")
    private let notificationsAvailable = Bundle.main.bundleURL.pathExtension == "app"

    override init() {
        super.init()
        if notificationsAvailable {
            UNUserNotificationCenter.current().delegate = self
        }
    }

    /// Asks for notification permission if it was never asked. The engine calls this when a session
    /// starts, so the prompt appears when the user can see why, not at launch.
    func prepare() {
        guard notificationsAvailable else { return }
        Task { await requestAuthorizationIfUndetermined() }
    }

    func send(_ event: FeedbackEvent) {
        NSSound(named: soundName(for: event))?.play()
        guard notificationsAvailable else { return }
        let content = makeContent(for: event)
        Task { await deliver(content) }
    }

    // MARK: Content

    private func soundName(for event: FeedbackEvent) -> NSSound.Name {
        switch event {
        case .focusCompleted, .breakCompleted: "Glass"
        case .overtimeStarted: "Pop"
        case .agentFinished, .agentNeedsYou: "Tink"
        }
    }

    private func makeContent(for event: FeedbackEvent) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        switch event {
        case .focusCompleted(let xp):
            content.title = "Focus session complete"
            content.body = xp > 0 ? "+\(xp) XP earned. Time for a break." : "Time for a break."
        case .breakCompleted(let mode):
            content.title = "\(mode.title) complete"
            content.body = "Ready to get back to Focus?"
        case .agentFinished(let kind):
            content.title = "\(kind.title) finished"
            content.body = "Your agent is waiting. Back to Focus?"
        case .agentNeedsYou(let kind):
            content.title = "\(kind.title) needs you"
            content.body = "Waiting for your permission."
        case .overtimeStarted(let mode):
            content.title = mode == .scrolling ? "Scrolling allowance used up" : "\(mode.title) is over"
            content.body = "Overtime is draining \(GamificationEngine.overtimeDrainPerMinute) XP per minute. Back to Focus?"
        }
        return content
    }

    // MARK: Delivery

    private func requestAuthorizationIfUndetermined() async {
        let center = UNUserNotificationCenter.current()
        guard await center.notificationSettings().authorizationStatus == .notDetermined else { return }
        do {
            _ = try await center.requestAuthorization(options: [.alert])
        } catch {
            logger.error("Notification authorization failed: \(error.localizedDescription)")
        }
    }

    private func deliver(_ content: UNMutableNotificationContent) async {
        let center = UNUserNotificationCenter.current()
        await requestAuthorizationIfUndetermined()
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional:
            break
        default:
            return
        }
        do {
            try await center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
        } catch {
            logger.error("Notification delivery failed: \(error.localizedDescription)")
        }
    }

    /// Show banners even while the (menu bar) app is frontmost.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner])
    }
}

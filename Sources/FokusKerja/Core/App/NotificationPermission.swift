import AppKit
import Observation
import UserNotifications

enum NotificationAuthorization: Equatable, Sendable {
    /// The user has not been asked yet.
    case undetermined
    /// Refused, or allowed with alerts switched off, so no banner can appear.
    case denied
    case allowed
    /// Not running as an app bundle (a bare `swift run` binary), where notifications do not exist.
    case unavailable
}

/// Reads whether FokusKerja may show notification banners. Behind a protocol so tests never ask
/// the system.
@MainActor
protocol NotificationAuthorizing {
    func status() async -> NotificationAuthorization
}

@MainActor
struct SystemNotificationAuthorizer: NotificationAuthorizing {
    func status() async -> NotificationAuthorization {
        guard Bundle.main.bundleURL.pathExtension == "app" else { return .unavailable }
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .undetermined
        case .denied: return .denied
        case .authorized, .provisional, .ephemeral:
            // Allowed, but unless alerts are explicitly enabled the user would never see a banner.
            return settings.alertSetting == .enabled ? .allowed : .denied
        @unknown default: return .undetermined
        }
    }
}

/// Whether the popover should tell the user that overtime can only play a sound, because they
/// turned notifications off. The permission itself is requested when a session first starts.
@MainActor
@Observable
final class NotificationPermission {
    static let dismissedKey = "com.fokuskerja.macos.notifications.hintDismissed.v1"
    static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!

    /// `nil` until the first `refresh()`.
    private(set) var status: NotificationAuthorization?
    private(set) var isDismissed: Bool

    @ObservationIgnored private let authorizer: any NotificationAuthorizing
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let openURL: (URL) -> Void

    init(
        authorizer: any NotificationAuthorizing = SystemNotificationAuthorizer(),
        defaults: UserDefaults = .standard,
        openURL: @escaping (URL) -> Void = { NSWorkspace.shared.open($0) }
    ) {
        self.authorizer = authorizer
        self.defaults = defaults
        self.openURL = openURL
        isDismissed = defaults.bool(forKey: Self.dismissedKey)
    }

    var shouldShowHint: Bool { status == .denied && !isDismissed }

    /// Asks the system again. Call when the popover opens and when the app becomes active, because
    /// the user may have changed the setting, or just answered the permission prompt.
    func refresh() async {
        status = await authorizer.status()
        // Once notifications work again, a later refusal deserves its own explanation.
        if status == .allowed, isDismissed {
            isDismissed = false
            defaults.removeObject(forKey: Self.dismissedKey)
        }
    }

    func dismissHint() {
        isDismissed = true
        defaults.set(true, forKey: Self.dismissedKey)
    }

    func openSystemSettings() {
        openURL(Self.settingsURL)
    }
}

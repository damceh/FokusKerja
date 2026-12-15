import Foundation
import os

/// The "Launch at Login" menu item's logic. Off until the user turns it on.
///
/// The state is never stored here: every read asks the system, so the checkmark stays right when
/// the user changes it in System Settings > Login Items.
@MainActor
final class LaunchAtLogin {
    enum MenuState: Equatable {
        case off, on
        /// Registered, waiting for the user's approval in System Settings.
        case pendingApproval
    }

    enum Result: Equatable {
        case changed
        /// Registered, but the user still has to approve it; System Settings was opened.
        case needsApproval
        case failed
    }

    private static let logger = Logger(subsystem: "com.fokuskerja.macos", category: "login-item")
    private let service: any LoginItemService

    init(service: any LoginItemService = SystemLoginItemService()) {
        self.service = service
    }

    var menuState: MenuState {
        switch service.status {
        case .enabled: .on
        case .requiresApproval: .pendingApproval
        case .notRegistered, .notFound: .off
        }
    }

    @discardableResult
    func toggle() -> Result {
        do {
            if menuState == .off {
                try service.register()
                if service.status == .requiresApproval {
                    service.openSystemSettings()
                    return .needsApproval
                }
            } else {
                try service.unregister()
            }
            return .changed
        } catch {
            Self.logger.error("Changing the login item failed: \(String(describing: error), privacy: .public)")
            return .failed
        }
    }
}

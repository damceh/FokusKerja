import ServiceManagement

enum LoginItemStatus: Equatable, Sendable {
    case notRegistered
    case enabled
    /// Registered, but macOS wants the user to approve it in System Settings > Login Items.
    case requiresApproval
    case notFound
}

/// The system's "open at login" registration for this app, behind a protocol so tests never touch
/// the real login items.
@MainActor
protocol LoginItemService: AnyObject {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
    func openSystemSettings()
}

/// `SMAppService.mainApp`: shows up in System Settings > General > Login Items, where the user can
/// also switch it off. It needs the app to run as a bundle.
@MainActor
final class SystemLoginItemService: LoginItemService {
    private var service: SMAppService { .mainApp }

    var status: LoginItemStatus {
        switch service.status {
        case .notRegistered: .notRegistered
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notFound: .notFound
        @unknown default: .notFound
        }
    }

    func register() throws { try service.register() }
    func unregister() throws { try service.unregister() }
    func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}

import Foundation
import Testing
@testable import FokusKerja

@MainActor
final class FakeLoginItemService: LoginItemService {
    var status: LoginItemStatus
    var registerError: (any Error)?
    var unregisterError: (any Error)?
    /// What `status` becomes after a successful `register()`.
    var statusAfterRegister: LoginItemStatus = .enabled
    private(set) var registerCalls = 0
    private(set) var unregisterCalls = 0
    private(set) var settingsOpened = 0

    init(_ status: LoginItemStatus = .notRegistered) { self.status = status }

    func register() throws {
        registerCalls += 1
        if let registerError { throw registerError }
        status = statusAfterRegister
    }

    func unregister() throws {
        unregisterCalls += 1
        if let unregisterError { throw unregisterError }
        status = .notRegistered
    }

    func openSystemSettings() { settingsOpened += 1 }
}

private struct Boom: Error {}

@MainActor
struct LaunchAtLoginTests {
    @Test(arguments: [
        (LoginItemStatus.notRegistered, LaunchAtLogin.MenuState.off),
        (.notFound, .off),
        (.enabled, .on),
        (.requiresApproval, .pendingApproval),
    ])
    func menuStateFollowsTheSystemStatus(status: LoginItemStatus, expected: LaunchAtLogin.MenuState) {
        #expect(LaunchAtLogin(service: FakeLoginItemService(status)).menuState == expected)
    }

    @Test func turningItOnRegistersAndReadsTheStatusBack() {
        let service = FakeLoginItemService(.notRegistered)
        let launch = LaunchAtLogin(service: service)

        #expect(launch.toggle() == .changed)

        #expect(service.registerCalls == 1)
        #expect(launch.menuState == .on)
    }

    @Test func turningItOffUnregisters() {
        let service = FakeLoginItemService(.enabled)
        let launch = LaunchAtLogin(service: service)

        #expect(launch.toggle() == .changed)

        #expect(service.unregisterCalls == 1)
        #expect(service.registerCalls == 0)
        #expect(launch.menuState == .off)
    }

    @Test func whenTheUserMustApproveItOpensLoginItemsSettings() {
        let service = FakeLoginItemService(.notRegistered)
        service.statusAfterRegister = .requiresApproval
        let launch = LaunchAtLogin(service: service)

        #expect(launch.toggle() == .needsApproval)

        #expect(service.settingsOpened == 1)
        #expect(launch.menuState == .pendingApproval)
    }

    @Test func aPendingApprovalIsWithdrawnByUnregistering() {
        let service = FakeLoginItemService(.requiresApproval)
        let launch = LaunchAtLogin(service: service)

        #expect(launch.toggle() == .changed)

        #expect(service.unregisterCalls == 1)
        #expect(launch.menuState == .off)
    }

    @Test func aFailureIsReportedAndTheStateIsReadBackNotAssumed() {
        let service = FakeLoginItemService(.notRegistered)
        service.registerError = Boom()
        let launch = LaunchAtLogin(service: service)

        #expect(launch.toggle() == .failed)

        #expect(launch.menuState == .off)
    }

    @Test func theStateIsAlwaysReadFromTheSystemSoChangesInSystemSettingsShowUp() {
        let service = FakeLoginItemService(.enabled)
        let launch = LaunchAtLogin(service: service)
        #expect(launch.menuState == .on)

        service.status = .notRegistered   // the user switched it off in System Settings

        #expect(launch.menuState == .off)
    }

    @Test func aFailedUnregisterIsReportedAndTheSystemStatusStaysEnabled() {
        let service = FakeLoginItemService(.enabled)
        service.unregisterError = Boom()
        let launch = LaunchAtLogin(service: service)

        #expect(launch.toggle() == .failed)

        #expect(service.unregisterCalls == 1)
        #expect(launch.menuState == .on)
    }
}

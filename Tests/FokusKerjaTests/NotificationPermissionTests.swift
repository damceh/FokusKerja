import Foundation
import Testing
@testable import FokusKerja

@MainActor
private final class FakeAuthorizer: NotificationAuthorizing {
    var current: NotificationAuthorization
    init(_ current: NotificationAuthorization) { self.current = current }
    func status() async -> NotificationAuthorization { current }
}

@MainActor
struct NotificationPermissionTests {
    private func make(_ status: NotificationAuthorization, scratch: ScratchDefaults, opened: LockedBox<[URL]> = LockedBox([])) -> (NotificationPermission, FakeAuthorizer) {
        let authorizer = FakeAuthorizer(status)
        let permission = NotificationPermission(
            authorizer: authorizer,
            defaults: scratch.defaults,
            openURL: { url in opened.mutate { $0.append(url) } }
        )
        return (permission, authorizer)
    }

    @Test func nothingIsShownBeforeTheFirstRefresh() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let (permission, _) = make(.denied, scratch: scratch)

        #expect(permission.shouldShowHint == false)
    }

    @Test(arguments: [
        (NotificationAuthorization.denied, true),
        (.undetermined, false),
        (.allowed, false),
        (.unavailable, false),
    ])
    func theHintIsShownOnlyWhenNotificationsAreDenied(status: NotificationAuthorization, shown: Bool) async {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let (permission, _) = make(status, scratch: scratch)

        await permission.refresh()

        #expect(permission.shouldShowHint == shown)
    }

    @Test func theHintFollowsTheSystemWhenTheUserChangesTheirMindInSystemSettings() async {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let (permission, authorizer) = make(.denied, scratch: scratch)
        await permission.refresh()
        #expect(permission.shouldShowHint)

        authorizer.current = .allowed
        await permission.refresh()

        #expect(permission.shouldShowHint == false)
    }

    @Test func dismissingTheHintHidesItAndIsRememberedAcrossLaunches() async {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let (permission, _) = make(.denied, scratch: scratch)
        await permission.refresh()

        permission.dismissHint()
        #expect(permission.shouldShowHint == false)

        let (relaunched, _) = make(.denied, scratch: scratch)
        await relaunched.refresh()
        #expect(relaunched.shouldShowHint == false)
    }

    @Test func allowingNotificationsAgainClearsTheDismissalSoALaterDenialIsExplainedAgain() async {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let (permission, authorizer) = make(.denied, scratch: scratch)
        await permission.refresh()
        permission.dismissHint()

        authorizer.current = .allowed
        await permission.refresh()
        authorizer.current = .denied
        await permission.refresh()

        #expect(permission.shouldShowHint)
    }

    @Test func openingSettingsGoesToTheNotificationsPane() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let opened = LockedBox<[URL]>([])
        let (permission, _) = make(.denied, scratch: scratch, opened: opened)

        permission.openSystemSettings()

        #expect(opened.value == [URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!])
    }
}

@MainActor
struct PermissionPromptTimingTests {
    @Test func theEngineOnlyAsksForPermissionWhenASessionStartsNotWhenItIsCreated() {
        let scratch = ScratchDefaults()
        defer { scratch.cleanUp() }
        let clock = FakeClock(.now)
        let feedback = RecordingFeedback()
        let store = DailyStore(defaults: scratch.defaults, now: { clock.now })
        let engine = TimerEngine(store: store, feedback: feedback, clock: { clock.now })
        #expect(feedback.prepareCalls == 0)

        engine.start()

        #expect(feedback.prepareCalls == 1)
    }
}

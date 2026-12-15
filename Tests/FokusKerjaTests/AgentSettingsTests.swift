import Foundation
import Testing
@testable import FokusKerja

@MainActor
struct AgentSettingsTests {
    let scratch = ScratchDefaults()

    private func makeObserver() -> AgentObserver {
        let nowhere = URL(fileURLWithPath: "/nonexistent-\(UUID().uuidString)")
        return AgentObserver(
            source: FileSystemSessionSource(root: { _ in nowhere }),
            hooks: StubHookEventSource(),
            monitorsContinuously: false
        )
    }

    @Test func everyAgentIsOffByDefaultAndNothingIsObserved() {
        defer { scratch.cleanUp() }
        let observer = makeObserver()
        let settings = AgentSettings(observer: observer, defaults: scratch.defaults)
        #expect(settings.enabled.isEmpty)
        #expect(observer.enabled.isEmpty)
    }

    @Test func turningAnAgentOnObservesItAndTurningItOffStops() {
        defer { scratch.cleanUp() }
        let observer = makeObserver()
        let settings = AgentSettings(observer: observer, defaults: scratch.defaults)

        settings.setEnabled(.omp, true)
        #expect(settings.enabled == [.omp])
        #expect(observer.enabled == [.omp])

        settings.setEnabled(.omp, false)
        #expect(settings.enabled.isEmpty)
        #expect(observer.enabled.isEmpty)
    }

    @Test func theChoiceSurvivesARelaunchAndIsAppliedToTheNewObserver() {
        defer { scratch.cleanUp() }
        AgentSettings(observer: makeObserver(), defaults: scratch.defaults).setEnabled(.claudeCode, true)

        let observer = makeObserver()
        let relaunched = AgentSettings(observer: observer, defaults: scratch.defaults)

        #expect(relaunched.enabled == [.claudeCode])
        #expect(observer.enabled == [.claudeCode])
    }

    @Test func aSavedNameThatNoLongerExistsIsIgnored() {
        defer { scratch.cleanUp() }
        scratch.defaults.set(["omp", "somethingRemoved"], forKey: AgentSettings.defaultsKey)
        let settings = AgentSettings(observer: makeObserver(), defaults: scratch.defaults)
        #expect(settings.enabled == [.omp])
    }

    @Test func settingTheSameValueAgainChangesNothing() {
        defer { scratch.cleanUp() }
        let settings = AgentSettings(observer: makeObserver(), defaults: scratch.defaults)
        settings.setEnabled(.omp, false)
        #expect(scratch.defaults.object(forKey: AgentSettings.defaultsKey) == nil)
    }
}

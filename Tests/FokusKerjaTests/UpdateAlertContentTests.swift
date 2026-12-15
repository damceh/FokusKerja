import Foundation
import Testing
@testable import FokusKerja

struct UpdateAlertContentTests {
    private let current = AppVersion("0.2.0")!

    @Test func anAvailableUpdateNamesBothVersionsAndOffersTheReleasePage() {
        let page = URL(string: "https://github.com/damceh/FokusKerja/releases/tag/v0.3.0")!

        let content = UpdateAlertContent(outcome: .available(AppVersion("0.3.0")!, releasePage: page), current: current)

        #expect(content.title == "FokusKerja 0.3.0 is available")
        #expect(content.message.contains("0.2.0"))
        #expect(content.primaryButton == "Open Release Page")
        #expect(content.secondaryButton == "Not Now")
        #expect(content.link == page)
    }

    @Test func upToDateSaysSoWithTheRunningVersionAndNoLink() {
        let content = UpdateAlertContent(outcome: .upToDate(current), current: current)

        #expect(content.title == "FokusKerja is up to date")
        #expect(content.message.contains("0.2.0"))
        #expect(content.primaryButton == "OK")
        #expect(content.secondaryButton == nil)
        #expect(content.link == nil)
    }

    @Test(arguments: [UpdateChecker.Failure.offline, .rateLimited, .badResponse])
    func everyFailureOffersTheReleasesPageSoTheUserCanCheckByHand(failure: UpdateChecker.Failure) {
        let content = UpdateAlertContent(outcome: .failed(failure), current: current)

        #expect(content.title == "Couldn’t check for updates")
        #expect(!content.message.isEmpty)
        #expect(content.primaryButton == "Open Releases Page")
        #expect(content.secondaryButton == "Cancel")
        #expect(content.link == UpdateChecker.releasesPage)
    }

    @Test func eachFailureHasItsOwnExplanation() {
        let messages = [UpdateChecker.Failure.offline, .rateLimited, .badResponse].map {
            UpdateAlertContent(outcome: .failed($0), current: current).message
        }
        #expect(Set(messages).count == 3)
    }
}

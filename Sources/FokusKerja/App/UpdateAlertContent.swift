import Foundation

/// What the "Check for Updates…" result says, separate from the `NSAlert` that shows it.
struct UpdateAlertContent: Equatable {
    let title: String
    let message: String
    let primaryButton: String
    let secondaryButton: String?
    /// Opened when the user chooses the primary button; `nil` when the alert is only informational.
    let link: URL?

    init(outcome: UpdateChecker.Outcome, current: AppVersion) {
        switch outcome {
        case .available(let latest, let page):
            title = String(localized: "FokusKerja \(latest.description) is available")
            message = String(localized: "You have \(current.description). Open the release page to download the new version.")
            primaryButton = String(localized: "Open Release Page")
            secondaryButton = String(localized: "Not Now")
            link = page
        case .upToDate(let version):
            title = String(localized: "FokusKerja is up to date")
            message = String(localized: "Version \(version.description) is the latest release.")
            primaryButton = String(localized: "OK")
            secondaryButton = nil
            link = nil
        case .failed(let failure):
            title = String(localized: "Couldn’t check for updates")
            message = switch failure {
            case .offline: String(localized: "There is no connection to GitHub right now. Check your internet connection and try again.")
            case .rateLimited: String(localized: "GitHub is limiting requests from your network right now. Try again in a few minutes.")
            case .badResponse: String(localized: "GitHub’s answer was not what FokusKerja expected.")
            }
            primaryButton = String(localized: "Open Releases Page")
            secondaryButton = String(localized: "Cancel")
            link = UpdateChecker.releasesPage
        }
    }
}

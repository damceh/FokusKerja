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
            title = "FokusKerja \(latest) is available"
            message = "You have \(current). Open the release page to download the new version."
            primaryButton = "Open Release Page"
            secondaryButton = "Not Now"
            link = page
        case .upToDate(let version):
            title = "FokusKerja is up to date"
            message = "Version \(version) is the latest release."
            primaryButton = "OK"
            secondaryButton = nil
            link = nil
        case .failed(let failure):
            title = "Couldn’t check for updates"
            message = switch failure {
            case .offline: "There is no connection to GitHub right now. Check your internet connection and try again."
            case .rateLimited: "GitHub is limiting requests from your network right now. Try again in a few minutes."
            case .badResponse: "GitHub’s answer was not what FokusKerja expected."
            }
            primaryButton = "Open Releases Page"
            secondaryButton = "Cancel"
            link = UpdateChecker.releasesPage
        }
    }
}

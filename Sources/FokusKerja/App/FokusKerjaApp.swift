import SwiftUI

/// The app has no windows of its own: `AppDelegate` owns the status item, the popover panel and
/// the floating pill. SwiftUI still needs one scene, so this is an empty Settings scene.
@main
struct FokusKerjaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

import AppKit

/// The app has no SwiftUI scene: `AppDelegate` owns the status item, the popover panel and the
/// floating pill. A SwiftUI `App` would need at least one scene, and even an empty `Settings`
/// scene opens a 900×450 window at launch.
@main
enum FokusKerjaMain {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.run()
    }
}

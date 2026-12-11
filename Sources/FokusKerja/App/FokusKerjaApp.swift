import SwiftUI

@main
struct FokusKerjaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            PopoverRootView(
                isPillVisible: appDelegate.pillController.isPillVisible,
                onTogglePill: { appDelegate.pillController.toggle() }
            )
            .environment(appDelegate.engine)
        } label: {
            MenuBarLabelView(engine: appDelegate.engine)
        }
        .menuBarExtraStyle(.window)
    }
}

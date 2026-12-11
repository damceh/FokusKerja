import SwiftUI

@main
struct FokusKerjaApp: App {
    @State private var engine = TimerEngine()

    var body: some Scene {
        MenuBarExtra {
            PopoverRootView()
                .environment(engine)
        } label: {
            MenuBarLabelView(engine: engine)
        }
        .menuBarExtraStyle(.window)
    }
}

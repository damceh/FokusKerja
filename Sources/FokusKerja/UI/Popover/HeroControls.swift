import SwiftUI

/// Fixed 46pt control slot; swaps between the standard and overtime controls with a fade.
struct HeroControls: View {
    @Environment(TimerEngine.self) private var engine

    private static let height: CGFloat = 46

    var body: some View {
        ZStack(alignment: .top) {
            if engine.isOvertime {
                HeroOvertimeControls().transition(.opacity)
            } else {
                HeroStandardControls().transition(.opacity)
            }
        }
        .frame(height: Self.height, alignment: .top)
        .adaptiveAnimation(SpringCurves.stateChange, value: engine.isOvertime)
    }
}

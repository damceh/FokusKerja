import SwiftUI

/// 24×24 circular control used in the pill's hover slot.
struct PillIconButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(Graphite.textPrimary)
            .frame(width: 24, height: 24)
            .background(Circle().fill(Graphite.pillControl))
            .contentShape(Circle())
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? SpringCurves.pressScale : 1)
            .animation(SpringCurves.pressFeedback, value: configuration.isPressed)
    }
}

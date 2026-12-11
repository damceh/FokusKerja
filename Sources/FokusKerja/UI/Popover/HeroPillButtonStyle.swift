import SwiftUI

/// Recessed-graphite pill used for Start / Pause / Resume / Reset.
struct HeroPillButtonStyle: ButtonStyle {
    let iconTint: Color
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(PillLabelStyle(iconTint: iconTint))
            .font(Graphite.Typography.labelMD)
            .foregroundStyle(Graphite.textPrimary)
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background(Capsule().fill(Graphite.pillControl))
            .contentShape(Capsule())
            .opacity(isEnabled ? 1 : 0.4)
            .pressFeedback(isPressed: configuration.isPressed)
    }
}

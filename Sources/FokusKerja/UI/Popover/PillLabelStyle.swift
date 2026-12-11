import SwiftUI

struct PillLabelStyle: LabelStyle {
    let iconTint: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(iconTint)
            configuration.title
        }
    }
}

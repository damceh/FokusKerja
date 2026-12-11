import SwiftUI

/// Tinted 18pt capsule used for the `+XP` and `-XP/m` readouts.
struct HeroDeltaCapsule: View {
    let text: String
    let tint: Color

    var body: some View {
        Text(text)
            .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, 8)
            .frame(height: 18)
            .background(Capsule().fill(tint.opacity(0.12)))
    }
}

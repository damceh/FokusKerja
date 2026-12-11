import SwiftUI

/// `Xm left` badge on the Scrolling card; turns red once the daily allowance is spent.
struct ScrollingQuotaBadge: View {
    let text: String
    let isExhausted: Bool

    var body: some View {
        let tint = isExhausted ? Graphite.systemRed : Graphite.systemPink
        Text(text)
            .font(.system(size: 10, weight: .semibold).monospacedDigit())
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, 6)
            .frame(height: 16)
            .background(Capsule().fill(tint.opacity(0.12)))
    }
}

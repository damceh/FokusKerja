import SwiftUI

/// Expandable footer for session durations, the daily focus goal and the scrolling allowance.
struct QuotasDrawerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var isExpanded: Bool

    private static let contentPadding: CGFloat = 16

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Graphite.hairline)
                .frame(height: Graphite.hairlineWidth)

            Button {
                withAnimation(SpringCurves.resolved(SpringCurves.stateChange, reduceMotion: reduceMotion)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 11, weight: .medium))
                    Text("Quotas & Durations")
                        .font(Graphite.Typography.labelMD)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up")
                        .font(.system(size: 10, weight: .semibold))
                        .rotationEffect(.degrees(isExpanded ? 0 : 180))
                }
                .foregroundStyle(Graphite.textTertiary)
                .padding(.horizontal, Graphite.popoverPadding + 2)
                .frame(height: 40)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Quotas and durations")
            .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")

            if isExpanded {
                QuotaRows()
                    .padding(.horizontal, Graphite.popoverPadding + 2)
                    .padding(.top, 2)
                    .padding(.bottom, Self.contentPadding - 2)
                    .transition(.opacity)
            }
        }
    }
}

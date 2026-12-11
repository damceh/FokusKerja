import SwiftUI

/// Expandable footer for session durations, the daily focus goal and the scrolling allowance.
///
/// The rows are always laid out; the drawer reveals them by animating their frame height, so the
/// header never jumps and the glass edge travels with the spring.
struct QuotasDrawerView: View {
    let isExpanded: Bool
    let onToggle: () -> Void

    @State private var rowsHeight: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Graphite.hairline)
                .frame(height: Graphite.hairlineWidth)

            Button(action: onToggle) {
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

            QuotaRows()
                .padding(.horizontal, Graphite.popoverPadding + 2)
                .padding(.top, 2)
                .padding(.bottom, 14)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowsHeight = $0 }
                .frame(height: isExpanded ? rowsHeight : 0, alignment: .top)
                .clipped()
                .opacity(isExpanded ? 1 : 0)
                .disabled(!isExpanded)
                .accessibilityHidden(!isExpanded)
        }
    }
}

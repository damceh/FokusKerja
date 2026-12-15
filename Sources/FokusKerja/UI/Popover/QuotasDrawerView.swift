import SwiftUI

/// Expandable footer for session durations, the daily focus goal and the scrolling allowance.
///
/// The rows are always laid out; the drawer reveals them by animating their frame height, so the
/// header never jumps and the glass edge travels with the spring.
struct QuotasDrawerView: View {
    let isExpanded: Bool
    let onToggle: () -> Void
    let onSetAgent: (AgentKind, Bool) -> Void
    /// Tallest the rows may be; taller content scrolls inside this height.
    let maximumRowsHeight: CGFloat

    @State private var rowsHeight: CGFloat = 0
    @State private var revealHook = false
    @Environment(ClaudeHookStatus.self) private var status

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
                .frame(height: PopoverLayout.drawerHeaderHeight - Graphite.hairlineWidth)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Quotas and durations")
            .accessibilityValue(isExpanded ? String(localized: "Expanded") : String(localized: "Collapsed"))

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        QuotaRows()
                        Rectangle()
                            .fill(Graphite.hairline)
                            .frame(height: Graphite.hairlineWidth)
                        AgentToggleRows(isExpanded: isExpanded) { kind, enabled in
                            revealHook = kind == .claudeCode && enabled
                            onSetAgent(kind, enabled)
                        } scrollToActions: {
                            proxy.scrollTo(ClaudeHookControls.anchor, anchor: .bottom)
                        }
                    }
                    .padding(.horizontal, Graphite.popoverPadding + 2)
                    .padding(.top, 2)
                    .padding(.bottom, 12)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { rowsHeight = $0 }
                }
                .onChange(of: status.phase) { old, phase in
                    guard isExpanded, phase != .unavailable, revealHook || old != .unavailable else { return }
                    proxy.scrollTo(ClaudeHookControls.anchor, anchor: .bottom)
                    revealHook = false
                }
            }
            // Short content never bounces; taller content scrolls, and the indicator flashes
            // as the drawer opens so the extra rows are not a secret.
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicatorsFlash(trigger: isExpanded)
            .frame(height: isExpanded ? min(rowsHeight, maximumRowsHeight) : 0, alignment: .top)
            .clipped()
            .opacity(isExpanded ? 1 : 0)
            .disabled(!isExpanded)
            .accessibilityHidden(!isExpanded)
        }
    }
}

import SwiftUI

/// 380×500pt popover shell. Grows downward only while the quotas drawer is open.
struct PopoverRootView: View {
    @Environment(TimerEngine.self) private var engine
    @State private var isDrawerExpanded = false

    var isPillVisible = false
    var onTogglePill: (() -> Void)?

    private static let baseHeight: CGFloat = 500

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: Graphite.gapMD) {
                HeaderTelemetryView(
                    isPillVisible: isPillVisible,
                    onTogglePill: onTogglePill,
                    onOpenSettings: {
                        withAnimation(SpringCurves.stateChange) { isDrawerExpanded.toggle() }
                    }
                )
                HeroRingView()
                TaskSlotView()
                ModeGridView()
            }
            .padding([.top, .horizontal], Graphite.popoverPadding)

            Spacer(minLength: 0)

            QuotasDrawerView(isExpanded: $isDrawerExpanded)
        }
        .frame(
            width: Graphite.popoverSize.width,
            height: Self.baseHeight + (isDrawerExpanded ? QuotasDrawerView.expandedExtraHeight : 0),
            alignment: .top
        )
        .graphiteGlass(isOvertime: engine.isOvertime)
        .background(ClearWindowBackground())
        .preferredColorScheme(.dark)
        .animation(SpringCurves.stateChange, value: isDrawerExpanded)
    }
}

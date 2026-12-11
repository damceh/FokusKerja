import SwiftUI

/// 380pt-wide popover shell, at least 500pt tall. Height follows the content, so opening the
/// quotas drawer grows the window downward and shows every row; the glass shape wraps the
/// whole stack so the 20pt corners and hairline stay intact at any height.
struct PopoverRootView: View {
    @Environment(TimerEngine.self) private var engine
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDrawerExpanded = false
    @State private var contentHeight = PopoverRootView.minimumHeight

    var isPillVisible = false
    var onTogglePill: (() -> Void)?

    private static let minimumHeight: CGFloat = 500

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: Graphite.gapMD) {
                HeaderTelemetryView(
                    isPillVisible: isPillVisible,
                    onTogglePill: onTogglePill,
                    onOpenSettings: {
                        withAnimation(SpringCurves.resolved(SpringCurves.stateChange, reduceMotion: reduceMotion)) {
                            isDrawerExpanded.toggle()
                        }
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
        .frame(width: Graphite.popoverSize.width)
        .frame(minHeight: Self.minimumHeight, alignment: .top)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        .graphiteGlass(isOvertime: engine.isOvertime)
        .background(ClearWindowBackground(contentHeight: contentHeight))
        .preferredColorScheme(.dark)
        .adaptiveAnimation(SpringCurves.stateChange, value: isDrawerExpanded)
    }
}

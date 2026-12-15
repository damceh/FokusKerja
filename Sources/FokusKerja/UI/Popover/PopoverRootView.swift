import SwiftUI

/// 380pt-wide popover shell, at least 500pt tall.
///
/// Opening the quotas drawer animates the glass taller with a spring while the window grows to
/// its final height at once (it is transparent, so only the glass is visible). Closing keeps the
/// window tall until the animation completes, then shrinks it. `onGeometryChange` only reports a
/// view's final layout size, never the animated intermediate values, which is why the window
/// height is tracked separately from the glass.
struct PopoverRootView: View {
    @Environment(TimerEngine.self) private var engine
    @Environment(AgentSettings.self) private var agentSettings
    @Environment(ClaudeHookStatus.self) private var hookStatus
    @Environment(NotificationPermission.self) private var notificationPermission
    @Environment(PopoverVisibility.self) private var visibility
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isDrawerExpanded = false
    @State private var contentHeight = PopoverRootView.minimumHeight
    @State private var windowHeight = PopoverRootView.minimumHeight
    @State private var topHeight: CGFloat = 0
    /// Mirrors `notificationPermission.shouldShowHint`, so the row can animate in step with the window.
    @State private var showsNotificationHint = false

    var isPillVisible = false
    var onTogglePill: (() -> Void)?
    /// Receives the height the hosting window should have; it keeps its top edge fixed.
    var onWindowHeightChange: (CGFloat) -> Void = { _ in }

    private static let minimumHeight: CGFloat = 500

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: Graphite.gapMD) {
                HeaderTelemetryView(
                    isPillVisible: isPillVisible,
                    onTogglePill: onTogglePill,
                    onOpenSettings: toggleDrawer
                )
                HeroRingView()
                TaskSlotView()
                ModeGridView()
                if showsNotificationHint {
                    NotificationHintRow(onDismiss: { notificationPermission.dismissHint() })
                        .transition(.opacity)
                }
                if !agentSettings.enabled.isEmpty {
                    AgentsStrip()
                        // Content can now exceed the 500 pt minimum, so no spacer slack is left
                        // between the strip and the drawer.
                        .padding(.bottom, Graphite.popoverPadding)
                        .transition(.opacity)
                }
            }
            .padding([.top, .horizontal], Graphite.popoverPadding)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { topHeight = $0 }

            Spacer(minLength: 0)

            QuotasDrawerView(
                isExpanded: isDrawerExpanded,
                onToggle: toggleDrawer,
                onSetAgent: setAgent,
                maximumRowsHeight: PopoverLayout.maximumDrawerRowsHeight(topHeight: topHeight)
            )
        }
        .frame(width: Graphite.popoverSize.width)
        .frame(minHeight: Self.minimumHeight, alignment: .top)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        .graphiteGlass(isOvertime: engine.isOvertime)
        // Pinned to the window height so the hosting view never centers the glass vertically.
        .frame(height: windowHeight, alignment: .top)
        .preferredColorScheme(.dark)
        .onChange(of: contentHeight) { _, newHeight in
            if newHeight > windowHeight { windowHeight = newHeight }
        }
        .onChange(of: windowHeight) { _, newHeight in
            onWindowHeightChange(newHeight)
        }
        // The answer to the notification prompt (or a change in System Settings) can arrive while
        // the popover is open, so look again whenever it opens.
        .task(id: visibility.isVisible) {
            if visibility.isVisible { await notificationPermission.refresh() }
        }
        .onChange(of: notificationPermission.shouldShowHint, initial: true) { _, shows in
            setNotificationHint(shows)
        }
        // "Remove All Data & Hook…" sends the user to the hook controls in the drawer.
        .onChange(of: hookStatus.isRemovalRequested) { _, requested in
            if requested { expandDrawer() }
        }
        .onAppear {
            if hookStatus.isRemovalRequested { expandDrawer() }
        }
    }

    /// Like the Agents strip: the glass animates with the drawer spring, the window grows at once
    /// and shrinks once the animation is done.
    private func setNotificationHint(_ shows: Bool) {
        guard shows != showsNotificationHint else { return }
        let curve = SpringCurves.resolved(SpringCurves.drawerReveal, reduceMotion: reduceMotion)
        withAnimation(curve, completionCriteria: .logicallyComplete) {
            showsNotificationHint = shows
        } completion: {
            windowHeight = contentHeight
        }
    }

    private func expandDrawer() {
        guard !isDrawerExpanded else { return }
        toggleDrawer()
    }

    private func toggleDrawer() {
        let curve = SpringCurves.resolved(SpringCurves.drawerReveal, reduceMotion: reduceMotion)
        withAnimation(curve, completionCriteria: .logicallyComplete) {
            isDrawerExpanded.toggle()
        } completion: {
            windowHeight = contentHeight
        }
    }

    /// Turning an Agent on or off adds or removes the strip. The glass animates with the drawer
    /// spring; the window grows at once and shrinks once the animation is done, like the drawer.
    private func setAgent(_ kind: AgentKind, _ isOn: Bool) {
        let curve = SpringCurves.resolved(SpringCurves.drawerReveal, reduceMotion: reduceMotion)
        withAnimation(curve, completionCriteria: .logicallyComplete) {
            agentSettings.setEnabled(kind, isOn)
        } completion: {
            windowHeight = contentHeight
        }
    }
}

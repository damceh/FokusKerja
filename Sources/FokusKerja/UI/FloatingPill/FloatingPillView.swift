import SwiftUI

/// 224×48 capsule. Every region has a fixed size, so hovering or entering overtime never
/// shifts the timer digits.
struct FloatingPillView: View {
    @Environment(TimerEngine.self) private var engine
    @State private var isHovering = false

    let onExpand: () -> Void
    let onDragChanged: () -> Void
    let onDragEnded: () -> Void

    var body: some View {
        let pill = PillPresentation(engine: engine)

        HStack(spacing: Graphite.gapSM) {
            Circle()
                .fill(pill.dotColor(isRunning: engine.isRunning))
                .frame(width: 6, height: 6)
                .adaptiveAnimation(SpringCurves.stateChange, value: pill.dotColor(isRunning: engine.isRunning))
                .accessibilityHidden(true)
            PillTextStack(pill: pill)
            Spacer(minLength: 0)
            PillTrailingSlot(
                isHovering: isHovering,
                isOvertime: pill.isOvertime,
                progress: engine.progress,
                isSessionActive: engine.hasActiveSession,
                tint: pill.accent,
                onExpand: onExpand
            )
        }
        .padding(.leading, Graphite.gapLG)
        .padding(.trailing, Graphite.gapMD)
        .frame(width: Graphite.pillSize.width, height: Graphite.pillSize.height)
        .graphiteGlass(isOvertime: pill.isOvertime, cornerRadius: Graphite.pillRadius)
        .contentShape(.rect(cornerRadius: Graphite.pillRadius))
        .gesture(
            DragGesture(minimumDistance: 3, coordinateSpace: .global)
                .onChanged { _ in onDragChanged() }
                .onEnded { _ in onDragEnded() }
        )
        .onHover { isHovering = $0 }
        .preferredColorScheme(.dark)
    }
}

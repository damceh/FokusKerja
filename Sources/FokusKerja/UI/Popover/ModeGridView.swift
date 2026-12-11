import SwiftUI

/// 2×2 mode selector. Selecting a mode ends the current session (see `TimerEngine.switchMode`).
struct ModeGridView: View {
    @Environment(TimerEngine.self) private var engine

    private let columns = [
        GridItem(.flexible(), spacing: Graphite.gapSM),
        GridItem(.flexible())
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: Graphite.gapSM) {
            ForEach(TimerMode.allCases) { mode in
                ModeCard(mode: mode)
            }
        }
    }
}

private struct ModeCard: View {
    let mode: TimerMode
    @Environment(TimerEngine.self) private var engine
    @State private var isHovering = false

    private var isSelected: Bool { engine.activeMode == mode }

    private var dotColor: Color? {
        guard isSelected, engine.hasActiveSession else { return nil }
        if engine.isOvertime { return Graphite.systemRed }
        return engine.isRunning ? mode.accentColor : Graphite.textMuted
    }

    private var scrollingMinutesLeft: String {
        TimeFormat.minutes(engine.session.scrollingRemainingSeconds) + " left"
    }

    var body: some View {
        Button {
            engine.switchMode(to: mode)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: mode.symbolName)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(mode.accentColor)
                        .frame(width: 16)
                    Text(mode.title)
                        .font(Graphite.Typography.labelMD)
                        .foregroundStyle(Graphite.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    Circle()
                        .fill(dotColor ?? .clear)
                        .frame(width: 6, height: 6)
                }
                Spacer(minLength: 0)
                HStack(spacing: 4) {
                    Text(subtitle)
                        .font(Graphite.Typography.labelSM)
                        .foregroundStyle(Graphite.textMuted)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if mode == .scrolling { quotaBadge }
                }
                .frame(height: 16)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 62, maxHeight: 62, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous)
                    .fill(isSelected
                          ? mode.accentColor.opacity(0.12)
                          : Color.white.opacity(isHovering ? 0.055 : 0.035))
            )
            .overlay(
                RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous)
                    .strokeBorder(mode.accentColor.opacity(isSelected ? 0.7 : 0), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous))
        }
        .buttonStyle(.tactilePress)
        .onHover { isHovering = $0 }
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: isHovering)
        .adaptiveAnimation(SpringCurves.stateChange, value: isSelected)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var subtitle: String {
        if mode == .scrolling {
            return "\(TimeFormat.minutes(engine.session.scrollingAllowanceSeconds))/day"
        }
        return TimeFormat.minutes(engine.session.duration(for: mode))
    }

    private var quotaBadge: some View {
        let exhausted = engine.session.scrollingRemainingSeconds <= 0
        let tint = exhausted ? Graphite.systemRed : Graphite.systemPink
        return Text(scrollingMinutesLeft)
            .font(.system(size: 10, weight: .semibold).monospacedDigit())
            .foregroundStyle(tint)
            .lineLimit(1)
            .padding(.horizontal, 6)
            .frame(height: 16)
            .background(Capsule().fill(tint.opacity(0.12)))
    }

    private var accessibilityText: String {
        mode == .scrolling ? "\(mode.title), \(scrollingMinutesLeft) today" : "\(mode.title), \(subtitle)"
    }
}

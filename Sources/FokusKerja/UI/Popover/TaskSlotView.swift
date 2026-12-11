import SwiftUI

/// 34pt recessed single-line task field. Long text scrolls horizontally; height never changes.
struct TaskSlotView: View {
    @Environment(TimerEngine.self) private var engine
    @FocusState private var isFocused: Bool

    var body: some View {
        @Bindable var engine = engine

        HStack(spacing: Graphite.gapSM) {
            TextField(
                "",
                text: $engine.currentTask,
                prompt: Text("What are you focusing on?").foregroundStyle(Graphite.textMuted)
            )
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .foregroundStyle(Graphite.textPrimary)
            .lineLimit(1)
            .focused($isFocused)
            .focusEffectDisabled()
            .onSubmit { engine.commitCurrentTask() }
            .accessibilityLabel("Current task")

            Image(systemName: "pencil")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(isFocused ? Graphite.textSecondary : Graphite.textMuted)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 10)
        .frame(height: 34)
        .background(
            RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous)
                .fill(Graphite.recessed)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous)
                .strokeBorder(isFocused ? Graphite.systemBlue.opacity(0.6) : Graphite.hairline,
                              lineWidth: isFocused ? 1 : Graphite.hairlineWidth)
        )
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: isFocused)
        .onChange(of: isFocused) { _, focused in
            if !focused { engine.commitCurrentTask() }
        }
    }
}

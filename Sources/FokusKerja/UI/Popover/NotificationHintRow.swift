import SwiftUI

/// Shown only when the user has turned notifications off: overtime then has only its sound.
struct NotificationHintRow: View {
    @Environment(NotificationPermission.self) private var permission
    var onDismiss: () -> Void

    var body: some View {
        HStack(spacing: Graphite.gapSM) {
            Image(systemName: "bell.slash")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Graphite.textTertiary)
                .accessibilityHidden(true)
            Text("Notifications are off. Overtime only plays a sound.")
                .font(Graphite.Typography.statusMicro)
                .foregroundStyle(Graphite.textTertiary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("Open Settings") { permission.openSystemSettings() }
                .font(Graphite.Typography.labelSM)
                .foregroundStyle(Graphite.textSecondary)
                .buttonStyle(.tactilePress)
            HeaderIconButton(symbol: "xmark", label: String(localized: "Dismiss"), tint: Graphite.textMuted, action: onDismiss)
        }
        .padding(.leading, Graphite.gapSM)
        .frame(minHeight: 32)
        .background(
            RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous)
                .fill(Graphite.recessed)
        )
        .accessibilityElement(children: .contain)
    }
}

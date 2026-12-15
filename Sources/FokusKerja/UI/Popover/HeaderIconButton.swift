import SwiftUI

struct HeaderIconButton: View {
    let symbol: String
    let label: String
    let tint: Color
    /// Shown as the tooltip. Defaults to `label`; use it to add a keyboard shortcut that VoiceOver
    /// should not read as part of the name.
    var help: String?
    let action: (() -> Void)?

    @State private var isHovering = false

    var body: some View {
        Button {
            action?()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(tint)
                .frame(width: 24, height: 24)
                .background(
                    RoundedRectangle(cornerRadius: Graphite.innerRadius, style: .continuous)
                        .fill(Color.white.opacity(isHovering && action != nil ? 0.07 : 0))
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.tactilePress)
        .disabled(action == nil)
        .opacity(action == nil ? 0.4 : 1)
        .onHover { isHovering = $0 }
        .adaptiveAnimation(SpringCurves.hoverCrossfade, value: isHovering)
        .accessibilityLabel(label)
        .help(help ?? label)
    }
}

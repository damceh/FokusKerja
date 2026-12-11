import SwiftUI

struct QuotaRow: View {
    let title: String
    let tint: Color
    let valueText: String
    let seconds: Int
    let step: Int
    let range: ClosedRange<Int>
    let isEditable: Bool
    let onChange: (Int) -> Void

    var body: some View {
        HStack(spacing: Graphite.gapSM) {
            Circle().fill(tint).frame(width: 6, height: 6)
            Text(title)
                .font(Graphite.Typography.labelMD)
                .foregroundStyle(Graphite.textSecondary)
                .lineLimit(1)
            Spacer(minLength: 0)
            HStack(spacing: 2) {
                StepButton(symbol: "minus", label: "Decrease \(title)",
                           isEnabled: isEditable && seconds - step >= range.lowerBound) {
                    onChange(seconds - step)
                }
                Text(valueText)
                    .font(Graphite.Typography.labelSM)
                    .foregroundStyle(Graphite.textPrimary)
                    .frame(minWidth: 52)
                StepButton(symbol: "plus", label: "Increase \(title)",
                           isEnabled: isEditable && seconds + step <= range.upperBound) {
                    onChange(seconds + step)
                }
            }
        }
        .frame(height: 28)
        .help(isEditable ? "" : "Reset the running session to edit this")
        .accessibilityElement(children: .contain)
    }
}

import SwiftUI

/// Frosted graphite surface: `.ultraThinMaterial` + graphite tint, a 1pt top-edge
/// specular highlight and a 0.5pt perimeter hairline. Overtime shifts the rim and
/// top wash to `systemRed`. No outer glow, no inner drop shadow.
struct GraphiteGlassModifier: ViewModifier {
    let isOvertime: Bool
    let cornerRadius: CGFloat

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .background {
                shape
                    .fill(.ultraThinMaterial)
                    .overlay { shape.fill(Graphite.popover.opacity(Graphite.popoverTintOpacity)) }
                    .overlay {
                        shape.fill(
                            LinearGradient(
                                colors: [isOvertime ? Graphite.overtimeTopWash : .clear, .clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                    }
            }
            .overlay {
                shape.strokeBorder(
                    isOvertime ? Graphite.overtimeRim : Graphite.hairline,
                    lineWidth: Graphite.hairlineWidth
                )
            }
            .overlay {
                // Highlight is brightest on the top edge and gone by the upper corners' curve end.
                shape
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(color: Graphite.specularTopEdge, location: 0),
                                .init(color: .clear, location: 0.12)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: Graphite.specularWidth
                    )
            }
            .clipShape(shape)
            .adaptiveAnimation(SpringCurves.stateChange, value: isOvertime)
    }
}

extension View {
    func graphiteGlass(
        isOvertime: Bool,
        cornerRadius: CGFloat = Graphite.popoverRadius
    ) -> some View {
        modifier(GraphiteGlassModifier(isOvertime: isOvertime, cornerRadius: cornerRadius))
    }
}

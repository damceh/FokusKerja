import SwiftUI

/// Tactile press feedback: scales to `SpringCurves.pressScale` while pressed.
struct TactilePressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .pressFeedback(isPressed: configuration.isPressed)
    }
}

extension ButtonStyle where Self == TactilePressButtonStyle {
    static var tactilePress: TactilePressButtonStyle { TactilePressButtonStyle() }
}

import SwiftUI

/// Menu bar label: the Hero Focus Ring glyph plus a live tabular countdown (`24:18`, `+04:32`)
/// while a session exists.
struct MenuBarLabelView: View {
    let engine: TimerEngine

    var body: some View {
        let presentation = MenuBarPresentation(engine: engine)
        HStack(spacing: 4) {
            Image(nsImage: FocusRingGlyph.image(for: presentation.glyph))
            if let title = presentation.title {
                Text(title).monospacedDigit()
            }
        }
    }
}

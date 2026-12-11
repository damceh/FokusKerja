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

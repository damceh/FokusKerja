import SwiftUI

/// Fixed 18pt slot between the timer and the controls: `+XP` after a session, the live
/// drain during overtime, empty otherwise. Its height never changes.
struct HeroDeltaSlot: View {
    @Environment(TimerEngine.self) private var engine

    private var overtimeDeltaText: String {
        let rate = String(localized: "-\(GamificationEngine.overtimeDrainPerMinute) XP/m")
        let drained = engine.currentOvertimeXPDrained
        return drained > 0 ? "\(rate) · -\(drained)" : rate
    }

    var body: some View {
        ZStack {
            if let xp = engine.recentXPDelta {
                HeroDeltaCapsule(text: "+\(xp) XP", tint: Graphite.systemGreen)
                    .transition(.opacity)
            } else if engine.isOvertime {
                HeroDeltaCapsule(text: overtimeDeltaText, tint: Graphite.systemRed)
                    .transition(.opacity)
            }
        }
        .frame(height: 18)
        .adaptiveAnimation(SpringCurves.stateChange, value: engine.recentXPDelta)
        .adaptiveAnimation(SpringCurves.stateChange, value: engine.isOvertime)
    }
}

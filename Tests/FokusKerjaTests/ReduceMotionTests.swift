import SwiftUI
import Testing
@testable import FokusKerja

@Suite("Reduce Motion curves and press feedback")
struct ReduceMotionTests {
    @Test(arguments: [
        SpringCurves.stateChange, SpringCurves.drawerReveal, SpringCurves.ringTick,
        SpringCurves.pressFeedback, SpringCurves.hoverCrossfade,
    ])
    func everyCurveCollapsesToTheSameShortEaseWhenReduced(curve: Animation) {
        #expect(SpringCurves.resolved(curve, reduceMotion: true) == SpringCurves.reducedMotion)
    }

    @Test(arguments: [
        SpringCurves.stateChange, SpringCurves.drawerReveal, SpringCurves.ringTick,
        SpringCurves.pressFeedback, SpringCurves.hoverCrossfade,
    ])
    func curvesAreUntouchedWhenMotionIsAllowed(curve: Animation) {
        #expect(SpringCurves.resolved(curve, reduceMotion: false) == curve)
    }

    @Test func pressScalesToNinetySevenPercentNormally() {
        #expect(SpringCurves.pressScale(reduceMotion: false) == 0.97)
        #expect(SpringCurves.pressOpacity(reduceMotion: false) == 1)
    }

    @Test func pressDimsInsteadOfScalingWhenReduced() {
        #expect(SpringCurves.pressScale(reduceMotion: true) == 1)
        #expect(SpringCurves.pressOpacity(reduceMotion: true) < 1)
    }
}

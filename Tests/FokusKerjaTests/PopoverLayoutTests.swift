import CoreGraphics
import Testing
@testable import FokusKerja

struct PopoverLayoutTests {
    @Test func theDrawerRowsGetWhateverIsLeftBelowTheCeiling() {
        let top: CGFloat = 459
        let rows = PopoverLayout.maximumDrawerRowsHeight(topHeight: top)
        #expect(rows == PopoverLayout.maximumHeight - top - PopoverLayout.drawerHeaderHeight)
        // Everything stacked reaches the ceiling and no further.
        #expect(top + PopoverLayout.drawerHeaderHeight + rows == PopoverLayout.maximumHeight)
    }

    @Test func aTallerTopLeavesLessRoomForTheRows() {
        #expect(
            PopoverLayout.maximumDrawerRowsHeight(topHeight: 523)
                < PopoverLayout.maximumDrawerRowsHeight(topHeight: 459)
        )
    }

    @Test func theRoomNeverGoesNegative() {
        #expect(PopoverLayout.maximumDrawerRowsHeight(topHeight: PopoverLayout.maximumHeight) == 0)
        #expect(PopoverLayout.maximumDrawerRowsHeight(topHeight: 5_000) == 0)
    }

    @Test func theCeilingFitsADisplayAsShortAsTheOldestSupportedLaptops() {
        // 800 pt display, minus the menu bar and the 2 pt gap under the status item.
        #expect(PopoverLayout.maximumHeight <= 800 - 33 - 2)
    }
}

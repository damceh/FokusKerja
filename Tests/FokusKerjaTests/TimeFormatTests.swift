import Foundation
import Testing
@testable import FokusKerja

/// Expected strings assume a Latin-digit, period-decimal locale such as `en_US`.
@Suite("TimeFormat output")
struct TimeFormatTests {
    @Test(arguments: [
        (0, "00:00"), (5, "00:05"), (59, "00:59"), (60, "01:00"), (600, "10:00"),
        (1458, "24:18"), (1500, "25:00"), (3599, "59:59"),
        (3600, "1:00:00"), (3872, "1:04:32"), (7200, "2:00:00"), (36_000, "10:00:00"),
        (-5, "00:00"),
    ])
    func clockReadout(seconds: Int, expected: String) {
        #expect(TimeFormat.clock(seconds) == expected)
    }

    @Test(arguments: [
        (0, "+00:00"), (5, "+00:05"), (59, "+00:59"), (272, "+04:32"), (3599, "+59:59"),
        (3600, "+1:00:00"), (3872, "+1:04:32"),
    ])
    func overtimeReadoutCarriesAPlusPrefix(seconds: Int, expected: String) {
        #expect(TimeFormat.overtime(seconds) == expected)
    }

    @Test(arguments: [
        (0, "0m"), (59, "0m"), (60, "1m"), (2700, "45m"), (3540, "59m"),
        (3600, "1h 00m"), (3900, "1h 05m"), (8100, "2h 15m"), (14_400, "4h 00m"), (14_700, "4h 05m"),
        (36_300, "10h 05m"), (-60, "0m"),
    ])
    func hoursAndMinutesKeepTheMinutePaddedOnceThereAreHours(seconds: Int, expected: String) {
        #expect(TimeFormat.hoursMinutes(seconds) == expected)
    }

    @Test(arguments: [(0, "0m"), (1, "1m"), (60, "1m"), (61, "2m"), (1500, "25m"), (-30, "0m")])
    func minutesRoundUp(seconds: Int, expected: String) {
        #expect(TimeFormat.minutes(seconds) == expected)
    }

    @Test(arguments: [(1.0, "1.0×"), (1.1, "1.1×"), (1.3, "1.3×"), (1.5, "1.5×")])
    func multiplierShowsOneDecimal(value: Double, expected: String) {
        #expect(TimeFormat.multiplier(value, locale: Locale(identifier: "en_US")) == expected)
    }

    @Test(arguments: [(1.0, "1,0×"), (1.3, "1,3×"), (1.5, "1,5×")])
    func multiplierUsesTheDecimalCommaWhereTheRegionDoes(value: Double, expected: String) {
        #expect(TimeFormat.multiplier(value, locale: Locale(identifier: "id_ID")) == expected)
    }

    @Test func multiplierFollowsTheCurrentRegionByDefault() {
        // The result depends on the machine's region, so compare with the same locale spelled out.
        #expect(TimeFormat.multiplier(1.3) == TimeFormat.multiplier(1.3, locale: .current))
    }
}

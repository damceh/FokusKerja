import Foundation

/// Display strings for timers and quotas. Every result is meant to be rendered with
/// `.monospacedDigit()` so ticking values never shift horizontally.
enum TimeFormat {
    /// `24:18`, or `1:04:32` once an hour or more is involved.
    static func clock(_ seconds: Int) -> String {
        let clamped = max(0, seconds)
        let duration = Duration.seconds(clamped)
        return clamped >= 3600
            ? duration.formatted(.time(pattern: .hourMinuteSecond(padHourToLength: 1)))
            : duration.formatted(.time(pattern: .minuteSecond(padMinuteToLength: 2)))
    }

    /// `+04:32` / `+1:04:32`.
    static func overtime(_ seconds: Int) -> String {
        "+" + clock(seconds)
    }

    /// `2h 15m`, `4h 00m`, `45m`, `0m`. The hour unit is localized (`2j 15m` in Indonesian).
    static func hoursMinutes(_ seconds: Int) -> String {
        let totalMinutes = max(0, seconds) / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        guard hours > 0 else { return "\(minutes)m" }
        return String(localized: "\(hours)h \(minutes.formatted(.number.precision(.integerLength(2...))))m")
    }

    /// Whole minutes rounded up: `25m`.
    static func minutes(_ seconds: Int) -> String {
        "\((max(0, seconds) + 59) / 60)m"
    }

    /// `1.3×`, or `1,3×` where the decimal separator is a comma. Follows the user's region by default.
    static func multiplier(_ value: Double, locale: Locale = .current) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(locale)) + "×"
    }
}

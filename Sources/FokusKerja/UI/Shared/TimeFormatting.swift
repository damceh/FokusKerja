import Foundation

/// Display strings for timers and quotas. Every result is meant to be rendered with
/// `.monospacedDigit()` so ticking values never shift horizontally.
enum TimeFormat {
    /// `24:18`, or `1:04:32` once an hour or more is involved.
    static func clock(_ seconds: Int) -> String {
        let s = max(0, seconds)
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, sec)
            : String(format: "%02d:%02d", m, sec)
    }

    /// `+04:32` / `+1:04:32`.
    static func overtime(_ seconds: Int) -> String {
        "+" + clock(seconds)
    }

    /// `2h 15m`, `4h 00m`, `45m`.
    static func hoursMinutes(_ seconds: Int) -> String {
        let total = max(0, seconds) / 60
        let h = total / 60, m = total % 60
        return h > 0 ? String(format: "%dh %02dm", h, m) : "\(m)m"
    }

    /// Whole minutes rounded up: `25m`.
    static func minutes(_ seconds: Int) -> String {
        "\((max(0, seconds) + 59) / 60)m"
    }

    /// `1.3×`.
    static func multiplier(_ value: Double) -> String {
        String(format: "%.1f×", value)
    }
}

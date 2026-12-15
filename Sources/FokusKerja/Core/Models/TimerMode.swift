import SwiftUI

enum TimerMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case focus
    case shortBreak
    case coffee
    case scrolling

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: String(localized: "Focus")
        case .shortBreak: String(localized: "Short Break")
        case .coffee: String(localized: "Coffee Time")
        case .scrolling: String(localized: "Scrolling")
        }
    }

    /// Default length in seconds. For `.scrolling` this is the daily allowance pool.
    var defaultDuration: Int {
        switch self {
        case .focus: 25 * 60
        case .shortBreak: 5 * 60
        case .coffee: 15 * 60
        case .scrolling: 25 * 60
        }
    }

    /// Only the daily-allowance and coffee modes turn into soft-friction overtime at `00:00`.
    /// Focus completes and Short Break simply ends.
    var entersOvertime: Bool {
        self == .coffee || self == .scrolling
    }

    var accentColor: Color {
        switch self {
        case .focus: Graphite.systemBlue
        case .shortBreak: Graphite.systemGreen
        case .coffee: Graphite.systemOrange
        case .scrolling: Graphite.systemPink
        }
    }

    var symbolName: String {
        switch self {
        case .focus: "scope"
        case .shortBreak: "figure.walk"
        case .coffee: "cup.and.saucer.fill"
        case .scrolling: "iphone.gen3"
        }
    }
}

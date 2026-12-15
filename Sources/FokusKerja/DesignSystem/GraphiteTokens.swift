import SwiftUI

/// Design tokens from `DESIGN.md` (Graphite utility system).
enum Graphite {

    // MARK: Surfaces

    static let canvas = Color(hex: 0x0E0E10)
    /// Rendered at `popoverTintOpacity` over `.ultraThinMaterial`.
    static let popover = Color(hex: 0x1E1E20)
    static let popoverTintOpacity: Double = 0.78
    static let recessed = Color(hex: 0x121214)
    static let card = Color(hex: 0x28282B)
    static let cardHover = Color(hex: 0x323236)
    static let pillControl = Color(hex: 0x36363A)

    // MARK: Typography colors

    static let textPrimary = Color(hex: 0xF5F5F7)
    static let textSecondary = Color(hex: 0xE5E5EA)
    static let textTertiary = Color(hex: 0xAEAEB2)
    static let textMuted = Color(hex: 0x8E8E93)

    // MARK: Semantic accents (macOS system colors)

    static let systemBlue = Color(hex: 0x0A84FF)
    static let systemGreen = Color(hex: 0x30D158)
    static let systemOrange = Color(hex: 0xFF9F0A)
    static let systemPink = Color(hex: 0xFF375F)
    static let systemRed = Color(hex: 0xFF453A)

    // MARK: Agent Bots (hues kept apart from the mode accents and overtime red)

    static let agentOrbitBody = Color(hex: 0xBF5AF2)
    static let agentOrbitOutline = Color(hex: 0x5E2A7E)
    static let agentEmberBody = Color(hex: 0xE8805C)
    static let agentEmberOutline = Color(hex: 0x7A3A24)
    static let agentSpark = Color(hex: 0xFFD60A)

    // MARK: Strokes & washes

    static let hairline = Color.white.opacity(0.08)
    static let specularTopEdge = Color.white.opacity(0.16)
    static let overtimeRim = Color(hex: 0xFF453A, opacity: 0.45)
    static let overtimeTopWash = Color(hex: 0xFF453A, opacity: 0.07)

    // MARK: Concentric geometry (innerRadius = popoverRadius - popoverPadding)

    static let popoverRadius: CGFloat = 20
    static let popoverPadding: CGFloat = 12
    static let innerRadius: CGFloat = popoverRadius - popoverPadding
    static let pillRadius: CGFloat = 24

    // MARK: Form factors

    static let popoverSize = CGSize(width: 380, height: 500)
    static let pillSize = CGSize(width: 224, height: 48)

    // MARK: Spacing

    static let gapXS: CGFloat = 4
    static let gapSM: CGFloat = 8
    static let gapMD: CGFloat = 12
    static let gapLG: CGFloat = 16

    // MARK: Stroke widths

    static let hairlineWidth: CGFloat = 0.5
    static let specularWidth: CGFloat = 1

    // MARK: Typography (SF Pro via system font; numerals are always tabular)

    enum Typography {
        static let displayTimer = Font.system(size: 44, weight: .regular).monospacedDigit()
        static let pillTimer = Font.system(size: 15, weight: .medium).monospacedDigit()
        static let labelMD = Font.system(size: 12, weight: .medium)
        static let labelSM = Font.system(size: 11, weight: .medium).monospacedDigit()
        static let statusMicro = Font.system(size: 10, weight: .semibold).monospacedDigit()
    }
}

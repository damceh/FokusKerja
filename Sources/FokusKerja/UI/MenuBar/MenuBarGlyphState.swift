import Foundation

/// What the menu bar's Hero Focus Ring glyph shows. Always monochrome (a template image), so
/// overtime is told apart by shape (a closed ring) and the `+MM:SS` text, never by color.
enum MenuBarGlyphState: Equatable {
    /// No session: the brand mark, a 75% arc.
    case idle
    /// A session is running: the arc follows its progress.
    case active(progress: Double)
    /// A paused session: the arc holds its last progress.
    case paused(progress: Double)
    /// Soft-friction overtime: the ring is closed.
    case overtime

    static let idleArcFraction = 0.75

    /// Portion of the ring drawn as the solid arc, `0...1`.
    var arcFraction: Double {
        switch self {
        case .idle: Self.idleArcFraction
        case .active(let progress), .paused(let progress): min(1, max(0, progress))
        case .overtime: 1
        }
    }
}

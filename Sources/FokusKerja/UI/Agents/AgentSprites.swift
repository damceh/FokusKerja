import SwiftUI

/// The pixel art for each Agent's bot. Drafts, kept in one file on purpose:
/// redrawing a bot means editing its rows below and nothing else.
///
/// Keys: `o` outline, `b` body, `w` eye white, `k` pupil or open mouth, `a` spark or `!`, `.` transparent.
enum AgentSprites {
    static func sprite(for kind: AgentKind, pose: AgentBotPose) -> PixelSprite {
        switch (kind, pose) {
        case (.omp, .sleep): orbitSleep
        case (.omp, .workA): orbitWorkA
        case (.omp, .workB): orbitWorkB
        case (.omp, .done): orbitDone
        case (.omp, .needsYou): orbitNeedsYou
        case (.omp, .stopped): orbitStopped
        case (.claudeCode, .sleep): emberSleep
        case (.claudeCode, .workA): emberWorkA
        case (.claudeCode, .workB): emberWorkB
        case (.claudeCode, .done): emberDone
        case (.claudeCode, .needsYou): emberNeedsYou
        case (.claudeCode, .stopped): emberStopped
        }
    }

    static func palette(for kind: AgentKind) -> [Character: Color] {
        let (outline, body) = switch kind {
        case .omp: (Graphite.agentOrbitOutline, Graphite.agentOrbitBody)
        case .claudeCode: (Graphite.agentEmberOutline, Graphite.agentEmberBody)
        }
        return [
            "o": outline,
            "b": body,
            "w": Graphite.textPrimary,
            "k": Graphite.popover,
            "a": Graphite.agentSpark,
        ]
    }

    // MARK: Orbit (omp): round head with an antenna

    private static let orbitSleep = PixelSprite([
        "............",
        ".....oo.....",
        ".oooooooooo.",
        ".obbbbbbbbo.",
        ".obbbbbbbbo.",
        ".oboobboobo.",
        ".obbbbbbbbo.",
        ".obbbbbbbbo.",
        ".oooooooooo.",
        "...o....o...",
        "...oo..oo...",
        "............",
    ])

    private static let orbitWorkA = PixelSprite([
        ".....aa.....",
        ".....oo.....",
        ".oooooooooo.",
        ".obbbbbbbbo.",
        ".obwwbbwwbo.",
        ".obkwbbkwbo.",
        ".obbbbbbbbo.",
        ".obbbbbbbbo.",
        ".oooooooooo.",
        "...o....o...",
        "...oo..oo...",
        "............",
    ])

    private static let orbitWorkB = PixelSprite([
        "............",
        "....a..a....",
        ".....oo.....",
        ".oooooooooo.",
        ".obbbbbbbbo.",
        ".obwkbbwkbo.",
        ".obwwbbwwbo.",
        ".obbbbbbbbo.",
        ".obbbbbbbbo.",
        ".oooooooooo.",
        "...o....o...",
        "...oo..oo...",
    ])

    private static let orbitDone = PixelSprite([
        ".....aa...a.",
        "a....oo.....",
        ".ooooooooooa",
        ".obwwbbwwbo.",
        ".obwkbbwkbo.",
        ".obobbbbobo.",
        ".obboooobbo.",
        ".obbbbbbbbo.",
        ".oooooooooo.",
        "...o....o...",
        "...oo..oo...",
        "............",
    ])

    private static let orbitNeedsYou = PixelSprite([
        ".....aa....a",
        ".....oo....a",
        ".oooooooooo.",
        ".obwwbbwwboa",
        ".obwkbbkwbo.",
        ".obbbbbbbbo.",
        ".obbbkkbbbo.",
        ".obbbkkbbbo.",
        ".obbbbbbbbo.",
        ".oooooooooo.",
        "...o....o...",
        "...oo..oo...",
    ])

    private static let orbitStopped = PixelSprite([
        "............",
        ".....oo.....",
        ".oooooooooo.",
        ".obbbbbbbbo.",
        ".obobbbbobo.",
        ".obbobbobbo.",
        ".obbbbbbbbo.",
        ".obbboobbbo.",
        ".oooooooooo.",
        "...o....o...",
        "...oo..oo...",
        "............",
    ])

    // MARK: Ember (Claude Code): eared, with a tail

    private static let emberSleep = PixelSprite([
        "..o......o..",
        "..oo....oo..",
        ".oboooooobo.",
        ".obbbbbbbbo.",
        ".obbbbbbbbo.",
        ".oboobboobo.",
        ".obbbbbbbboo",
        ".obbbbbbbboo",
        ".oooooooooo.",
        "..oo....oo..",
        "............",
        "............",
    ])

    private static let emberWorkA = PixelSprite([
        "..o......o..",
        "..oo....oo..",
        ".oboooooobo.",
        ".obbbbbbbbo.",
        ".obwwbbwwbo.",
        ".obkwbbkwboa",
        ".obbbbbbbboo",
        ".obbbbbbbboo",
        ".oooooooooo.",
        "..oo....oo..",
        "............",
        "............",
    ])

    private static let emberWorkB = PixelSprite([
        "............",
        "...o.....o..",
        "..oo....oo..",
        ".oboooooobo.",
        ".obbbbbbbbo.",
        ".obwkbbwkbo.",
        ".obwwbbwwbo.",
        ".obbbbbbbboo",
        ".obbbbbbbboo",
        ".ooooooooooa",
        "..oo....oo..",
        "............",
    ])

    private static let emberDone = PixelSprite([
        "a.o..a...o.a",
        "..oo.a..oo..",
        ".oboooooobo.",
        ".obwwbbwwbo.",
        ".obwkbbwkbo.",
        ".obobbbboboa",
        ".obboooobboo",
        ".obbbbbbbboo",
        ".oooooooooo.",
        "..oo....oo..",
        "............",
        "............",
    ])

    private static let emberNeedsYou = PixelSprite([
        "..o......o.a",
        "..oo....oo.a",
        ".oboooooobo.",
        ".obwwbbwwboa",
        ".obwkbbkwbo.",
        ".obbbbbbbbo.",
        ".obbbkkbbbo.",
        ".obbbkkbbboo",
        ".obbbbbbbboo",
        ".oooooooooo.",
        "..oo....oo..",
        "............",
    ])

    private static let emberStopped = PixelSprite([
        "..o......o..",
        "..oo....oo..",
        ".oboooooobo.",
        ".obbbbbbbbo.",
        ".obobbbobbo.",
        ".obbobbbobo.",
        ".obbbbbbbboo",
        ".obbboobbboo",
        ".oooooooooo.",
        "..oo....oo..",
        "............",
        "............",
    ])}

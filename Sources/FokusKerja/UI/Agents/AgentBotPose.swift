/// What a bot looks like. `workA` and `workB` differ only in where the eyes look and which
/// spark pixels glow; swapping them reads as "looking around and thinking".
enum AgentBotPose: CaseIterable {
    case sleep
    case workA
    case workB
    case done
    case needsYou
    case stopped
}

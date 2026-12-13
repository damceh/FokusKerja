import Observation

/// Drives the pill's entrance: `false` while it is off screen or leaving, `true` once it is
/// settled. The view maps it to a subtle scale and offset.
@MainActor
@Observable
final class PillEntranceModel {
    var isPresented = false
}

import Foundation

/// Where session files come from. A protocol so tests can supply files without a disk.
protocol SessionFileSource: Sendable {
    /// Session files of `kind` modified after `modifiedAfter`, with their modification dates.
    func recentSessionFiles(for kind: AgentKind, modifiedAfter: Date) -> [(url: URL, modified: Date)]

    /// The last `maxBytes` of the file, or `nil` when it cannot be read. `startedMidFile` is
    /// `true` when that is not the whole file.
    func tail(of url: URL, maxBytes: Int) -> (data: Data, startedMidFile: Bool)?
}

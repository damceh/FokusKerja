import CoreServices
import Foundation

/// Calls `handler` on the main actor, coalesced over `latency`, whenever a file under `paths`
/// changes. Event-driven: nothing runs while the files are quiet.
@MainActor
final class FileEventStream {
    private var stream: FSEventStreamRef?
    private let handler: @MainActor () -> Void

    /// `nil` when the system refuses to create the stream.
    init?(paths: [String], latency: TimeInterval, handler: @escaping @MainActor () -> Void) {
        self.handler = handler

        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )
        guard let stream = FSEventStreamCreate(
            nil,
            Self.callback,
            &context,
            paths as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            latency,
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagFileEvents)
        ) else { return nil }

        FSEventStreamSetDispatchQueue(stream, DispatchQueue.main)
        guard FSEventStreamStart(stream) else {
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
            return nil
        }
        self.stream = stream
    }

    isolated deinit {
        invalidate()
    }

    func invalidate() {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        self.stream = nil
    }

    private static let callback: FSEventStreamCallback = { _, info, _, _, _, _ in
        guard let info else { return }
        let owner = Unmanaged<FileEventStream>.fromOpaque(info).takeUnretainedValue()
        MainActor.assumeIsolated { owner.handler() }
    }
}

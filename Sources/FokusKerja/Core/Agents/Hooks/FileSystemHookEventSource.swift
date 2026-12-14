import Foundation

struct FileSystemHookEventSource: HookEventSource {
    let directory: URL?

    init(root: URL? = AgentKind.claudeCode.hookEventsDirectory) {
        directory = root
    }

    func events(for kind: AgentKind) -> [AgentHookEvent] {
        guard kind == .claudeCode else { return [] }
        var events: [AgentHookEvent] = []
        forEachEvent { _, event in events.append(event) }
        return events
    }

    func prune(olderThan cutoff: Date) {
        forEachEvent(olderThan: cutoff) { url, _ in
            try? FileManager.default.removeItem(at: url)
        }
    }

    /// Only a regular file named for the session inside it belongs to this channel.
    private func forEachEvent(olderThan cutoff: Date? = nil, _ visit: (URL, AgentHookEvent) -> Void) {
        guard let directory else { return }
        var keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey]
        if cutoff != nil { keys.append(.contentModificationDateKey) }
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]
        ) else { return }

        let requested = Set(keys)
        for file in files where file.pathExtension == "json" {
            let id = file.deletingPathExtension().lastPathComponent
            guard AgentHookEvent.isValidSessionID(id),
                  let values = try? file.resourceValues(forKeys: requested), values.isRegularFile == true,
                  let size = values.fileSize, size <= 1024 else { continue }
            if let cutoff {
                guard let modified = values.contentModificationDate, modified < cutoff else { continue }
            }
            guard let data = try? Data(contentsOf: file),
                  let event = AgentHookEvent.parse(data), event.sessionID == id else { continue }
            visit(file, event)
        }
    }
}

import Foundation

/// Reads session files from disk: `<root>/<project folder>/<session>.jsonl`.
///
/// Only that one level of project folders is listed. Subagent transcripts live deeper
/// (`<project>/<session>/...`) and would otherwise be counted as sessions of their own.
struct FileSystemSessionSource: SessionFileSource {
    let root: @Sendable (AgentKind) -> URL

    init(root: @escaping @Sendable (AgentKind) -> URL = { $0.sessionRoot }) {
        self.root = root
    }

    func recentSessionFiles(for kind: AgentKind, modifiedAfter: Date) -> [(url: URL, modified: Date)] {
        let manager = FileManager.default
        let keys: [URLResourceKey] = [.contentModificationDateKey, .isDirectoryKey]
        let options: FileManager.DirectoryEnumerationOptions = [.skipsHiddenFiles]

        guard let projects = try? manager.contentsOfDirectory(
            at: root(kind), includingPropertiesForKeys: keys, options: options
        ) else { return [] }

        var files: [(url: URL, modified: Date)] = []
        for project in projects where (try? project.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true {
            guard let children = try? manager.contentsOfDirectory(
                at: project, includingPropertiesForKeys: keys, options: options
            ) else { continue }
            for child in children where child.pathExtension == "jsonl" {
                guard let modified = (try? child.resourceValues(forKeys: [.contentModificationDateKey]))?
                    .contentModificationDate, modified > modifiedAfter else { continue }
                files.append((child, modified))
            }
        }
        return files
    }

    func tail(of url: URL, maxBytes: Int) -> (data: Data, startedMidFile: Bool)? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let size = try? handle.seekToEnd() else { return nil }

        let offset = size > UInt64(maxBytes) ? size - UInt64(maxBytes) : 0
        guard (try? handle.seek(toOffset: offset)) != nil,
              let data = try? handle.readToEnd() else { return nil }
        return (data, offset > 0)
    }
}

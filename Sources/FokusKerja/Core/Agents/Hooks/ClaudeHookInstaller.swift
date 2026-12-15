import CryptoKit
import Darwin
import Foundation

struct ClaudeHookInstaller: Sendable {
    struct Preview: Equatable, Sendable {
        let additions: [String]
        let removals: [String]
        let settingsPath: String
        let backupName: String
        fileprivate let version: Version
        fileprivate let digest: SHA256.Digest
    }

    struct Receipt: Sendable {
        let backupName: String?
    }

    enum InstallError: Error, Equatable {
        case unavailable, changedWhileEditing, validationFailed
    }

    private let settingsURL: URL
    private let supportDirectory: URL
    private let clock: @Sendable () -> Date
    private let beforeReplace: @Sendable () throws -> Void

    init(
        settingsURL: URL = URL.homeDirectory.appending(path: ".claude/settings.json"),
        supportDirectory: URL = URL.homeDirectory.appending(path: "Library/Application Support/FokusKerja"),
        clock: @escaping @Sendable () -> Date = { .now },
        beforeReplace: @escaping @Sendable () throws -> Void = {}
    ) {
        self.settingsURL = settingsURL
        self.supportDirectory = supportDirectory
        self.clock = clock
        self.beforeReplace = beforeReplace
    }

    func preview() throws -> Preview {
        let original = try settings(confirming: nil)
        let text = try original.text()
        let edit = try Self.installation(in: text)
        return Preview(
            additions: edit.additions,
            removals: edit.additions.isEmpty ? try ClaudeSettingsEditor.removalBlocks(in: text) : [],
            settingsPath: settingsURL.path,
            backupName: nextBackupName(after: try backups().last),
            version: original.version,
            digest: SHA256.hash(data: original.data)
        )
    }

    func install(confirming preview: Preview? = nil) throws -> Receipt {
        try apply(installing: true, confirming: preview)
    }

    func remove(confirming preview: Preview? = nil) throws {
        _ = try apply(installing: false, confirming: preview)
    }

    /// Restores the script a hook entry points to when it is missing, an older managed version,
    /// or the current one without execute permission. A script with local edits or a newer
    /// version is left alone. It never reads Claude's settings.
    func repairScript() throws {
        guard let script = try Snapshot.read(scriptURL) else {
            return try ClaudeHookScript.install(into: supportDirectory)
        }
        if script.data == Data(ClaudeHookScript.contents.utf8) {
            guard script.version.permissions != 0o755 else { return }
        } else {
            guard let text = String(data: script.data, encoding: .utf8),
                  let installed = Self.scriptVersion(text), let bundled = Self.scriptVersion(ClaudeHookScript.contents),
                  installed < bundled else { return }
        }
        try ClaudeHookScript.install(into: supportDirectory)
    }

    private var scriptURL: URL { supportDirectory.appending(path: "claude-hook.sh") }

    private func installScript() throws {
        _ = try Snapshot.read(scriptURL) // refuses a symbolic link before anything is written
        try ClaudeHookScript.install(into: supportDirectory)
    }

    private static func scriptVersion(_ text: String) -> UInt? {
        let prefix = "#!/bin/sh\n# FokusKerja agent hook v"
        guard text.hasPrefix(prefix) else { return nil }
        let line = text.dropFirst(prefix.count)
        guard let end = line.firstIndex(of: "."), let version = UInt(line[..<end]),
              String(version) == line[..<end] else { return nil }
        return version
    }

    private static func installation(in text: String) throws -> ClaudeSettingsEditor.Installation {
        try ClaudeSettingsEditor.installing(into: text, command: ClaudeSettingsEditor.command, events: ClaudeHookEvent.allCases)
    }

    private func settings(confirming preview: Preview?) throws -> Snapshot {
        guard let original = try Snapshot.read(settingsURL) else {
            throw preview == nil ? InstallError.unavailable : InstallError.changedWhileEditing
        }
        if let preview {
            guard preview.settingsPath == settingsURL.path, preview.version == original.version,
                  preview.digest == SHA256.hash(data: original.data) else { throw InstallError.changedWhileEditing }
        }
        return original
    }

    private var folder: URL { settingsURL.deletingLastPathComponent() }

    private func apply(installing: Bool, confirming preview: Preview?) throws -> Receipt {
        let original = try settings(confirming: preview)
        let text = try original.text()
        let edited = if installing {
            try Self.installation(in: text).text
        } else {
            try ClaudeSettingsEditor.removing(from: text)
        }
        guard !edited.utf8.elementsEqual(original.data) else {
            return Receipt(backupName: nil)
        }

        if let preview, installing ? preview.additions.isEmpty : preview.removals.isEmpty {
            throw InstallError.changedWhileEditing
        }
        let directory = Darwin.open(Self.path(folder), O_RDONLY | O_DIRECTORY | O_NOFOLLOW_ANY | O_CLOEXEC)
        guard directory >= 0 else { throw InstallError.changedWhileEditing }
        defer { close(directory) }
        let previous = try backups()
        let name = preview?.backupName ?? nextBackupName(after: previous.last)
        let backup = try original.create(name, in: folder, directory: directory)
        var replaced = false
        defer {
            if replaced {
                for old in previous.dropLast(2) { Self.discard(old.name, version: old.version, directory: directory) }
            } else {
                Self.discard(name, version: backup.version, directory: directory)
            }
        }

        let temporary = ".fokuskerja-\(UUID().uuidString)"
        let temporaryURL = folder.appending(path: temporary)
        let staged = try original.create(temporary, in: folder, directory: directory, data: Data(edited.utf8))
        var cleanup = staged.version
        defer { Self.discard(temporary, version: cleanup, directory: directory) }

        // Swapping keeps the original inode available for rollback, including its permissions and dates.
        func exchange() throws {
            guard renameatx_np(directory, temporary, directory, settingsURL.lastPathComponent, UInt32(RENAME_SWAP)) == 0
            else { throw InstallError.changedWhileEditing }
        }
        try beforeReplace()
        guard (try? Snapshot.read(folder.appending(path: name))) == backup,
              (try? Snapshot.read(temporaryURL)) == staged,
              (try? Snapshot.read(settingsURL)) == original else { throw InstallError.changedWhileEditing }
        try exchange()
        replaced = true
        cleanup = original.version
        do {
            guard (try? Snapshot.read(temporaryURL)) == original else { throw InstallError.changedWhileEditing }
            if installing { try installScript() }
            guard let current = try Snapshot.read(settingsURL), current == staged else { throw InstallError.changedWhileEditing }
            guard ClaudeSettingsEditor.isInstalled(in: try current.text()) == installing else { throw InstallError.validationFailed }
        } catch {
            // A concurrent save belongs to the other writer, even if our script installation failed.
            guard (try? Snapshot.read(settingsURL)) == staged else { throw InstallError.changedWhileEditing }
            try exchange()
            // A save between the check and the swap is now in the temporary slot. Put it back.
            guard (try? Snapshot.read(temporaryURL)) == staged else {
                if (try? Snapshot.read(settingsURL)) == original { try exchange() }
                throw InstallError.changedWhileEditing
            }
            cleanup = staged.version
            throw error
        }
        return Receipt(backupName: name)
    }

    private static let timestamp: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter
    }()

    private var backupPrefix: String { settingsURL.lastPathComponent + ".fokuskerja-backup-" }
    private typealias Backup = (name: String, date: Date, version: Version)

    private func backups() throws -> [Backup] {
        let prefix = backupPrefix
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path)
        return names.compactMap { name -> Backup? in
            guard name.hasPrefix(prefix) else { return nil }
            let suffix = String(name.dropFirst(prefix.count))
            guard suffix.utf8.count == 15, let date = Self.timestamp.date(from: suffix),
                  Self.timestamp.string(from: date) == suffix else { return nil }
            var info = stat()
            guard lstat(Self.path(folder.appending(path: name)), &info) == 0,
                  let version = Version(info) else { return nil }
            return (name, date, version)
        }.sorted { $0.date < $1.date }
    }

    private func nextBackupName(after latest: Backup?) -> String {
        let now = clock()
        let date = latest.map { max(now, $0.date.addingTimeInterval(1)) } ?? now
        return backupPrefix + Self.timestamp.string(from: date)
    }

    // macOS exposes these system directories through symlinks; reject links anywhere below them.
    private static func path(_ url: URL) -> String {
        let path = url.path
        return path.hasPrefix("/var/") || path.hasPrefix("/tmp/") ? "/private" + path : path
    }

    private static func discard(_ name: String, version: Version, directory: Int32) {
        var info = stat()
        guard fstatat(directory, name, &info, AT_SYMLINK_NOFOLLOW) == 0, Version(info) == version else { return }
        unlinkat(directory, name, 0)
    }

    fileprivate struct Version: Equatable, Sendable {
        let device: dev_t
        let inode: ino_t
        let size: off_t
        let seconds: time_t
        let nanoseconds: Int
        let permissions: mode_t

        init?(_ info: stat) {
            guard info.st_mode & mode_t(S_IFMT) == mode_t(S_IFREG) else { return nil }
            device = info.st_dev
            inode = info.st_ino
            size = info.st_size
            seconds = info.st_mtimespec.tv_sec
            nanoseconds = info.st_mtimespec.tv_nsec
            permissions = info.st_mode & 0o7777
        }

        static func read(_ descriptor: Int32) throws -> Self {
            var info = stat()
            guard fstat(descriptor, &info) == 0, let version = Self(info) else { throw InstallError.unavailable }
            return version
        }
    }

    private struct Snapshot: Equatable {
        let data: Data
        let version: Version

        func text() throws -> String {
            guard let text = String(data: data, encoding: .utf8) else { throw ClaudeSettingsEditor.EditError.notValidJSON }
            return text
        }

        static func read(_ url: URL) throws -> Self? {
            let descriptor = Darwin.open(ClaudeHookInstaller.path(url), O_RDONLY | O_NOFOLLOW_ANY | O_NONBLOCK | O_CLOEXEC)
            if descriptor < 0, errno == ENOENT { return nil }
            guard descriptor >= 0 else { throw InstallError.unavailable }
            defer { close(descriptor) }
            let version = try Version.read(descriptor)
            let data = try FileHandle(fileDescriptor: descriptor, closeOnDealloc: false).readToEnd() ?? Data()
            guard try Version.read(descriptor) == version, data.count == version.size else { throw InstallError.changedWhileEditing }
            return Self(data: data, version: version)
        }

        func create(_ name: String, in folder: URL, directory: Int32, data: Data? = nil) throws -> Self {
            let url = folder.appending(path: name)
            let flags = O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW_ANY | O_CLOEXEC
            let descriptor = Darwin.open(ClaudeHookInstaller.path(url), flags, mode_t(0o600))
            guard descriptor >= 0 else {
                throw errno == EEXIST ? InstallError.changedWhileEditing : InstallError.unavailable
            }
            defer { close(descriptor) }
            let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: false)
            let contents = data ?? self.data
            do {
                try handle.write(contentsOf: contents)
                guard fchmod(descriptor, version.permissions) == 0 else { throw InstallError.unavailable }
                try handle.synchronize()
                return Self(data: contents, version: try Version.read(descriptor))
            } catch {
                if let partial = try? Version.read(descriptor) {
                    ClaudeHookInstaller.discard(name, version: partial, directory: directory)
                }
                throw error
            }
        }
    }
}

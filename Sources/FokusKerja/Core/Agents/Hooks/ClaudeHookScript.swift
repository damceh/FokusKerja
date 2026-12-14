import Foundation

enum ClaudeHookScript {
    static let marker = "FokusKerja/claude-hook.sh"
    static let contents = #"""
    #!/bin/sh
    # FokusKerja agent hook v1. Records only the event name, the session id and the time,
    # one small file per session. It never reads or stores anything else from the payload.
    dir="$HOME/Library/Application Support/FokusKerja/agent-events/claude"
    payload=$(cat 2>/dev/null) || exit 0
    event=$(printf '%s' "$payload" | grep -o '"hook_event_name"[[:space:]]*:[[:space:]]*"[A-Za-z]*"' | head -n 1 | sed 's/.*"\([A-Za-z]*\)"$/\1/')
    session=$(printf '%s' "$payload" | grep -o '"session_id"[[:space:]]*:[[:space:]]*"[A-Za-z0-9_-]*"' | head -n 1 | sed 's/.*"\([A-Za-z0-9_-]*\)"$/\1/')
    case "$event" in
      PermissionRequest|Elicitation|PostToolUse|PostToolUseFailure|Stop|UserPromptSubmit|SessionEnd) ;;
      *) exit 0 ;;
    esac
    [ -n "$session" ] || exit 0
    mkdir -p "$dir" 2>/dev/null || exit 0
    tmp="$dir/.$session.$$"
    printf '{"e":"%s","s":"%s","t":%s}\n' "$event" "$session" "$(date +%s)" > "$tmp" 2>/dev/null \
      && mv -f "$tmp" "$dir/$session.json" 2>/dev/null
    rm -f "$tmp" 2>/dev/null
    exit 0

    """#

    static func install(into supportDirectory: URL) throws {
        let files = FileManager.default
        let script = supportDirectory.appending(path: "claude-hook.sh")
        let data = Data(contents.utf8)
        try files.createDirectory(at: supportDirectory, withIntermediateDirectories: true)
        let attributes = try? files.attributesOfItem(atPath: script.path)
        if attributes?[.type] as? FileAttributeType == .typeRegular,
           try Data(contentsOf: script) == data {
            if attributes?[.posixPermissions] as? Int == 0o755 { return }
        } else {
            try data.write(to: script, options: .atomic)
        }
        try files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: script.path)
    }
}

import AppKit
import SwiftUI

struct ClaudeHookControls: View {
    static let anchor = "claude-hook-controls"

    static func copySnippet(_ snippet: String, to pasteboard: NSPasteboard) -> Bool {
        pasteboard.clearContents()
        return pasteboard.setString(snippet, forType: .string)
    }

    @Environment(ClaudeHookStatus.self) private var status
    let scrollToActions: () -> Void

    var body: some View {
        Group {
            switch status.phase {
            case .unavailable:
                EmptyView()
            case .notInstalled, .declined:
                Button("Add the needs-you hook…") { status.offer() }
                    .frame(height: 24)
            case .offered:
                if let preview = status.preview {
                    ClaudeHookOfferCard(preview: preview, scrollToActions: scrollToActions)
                }
            case .installed:
                if let preview = status.preview {
                    ClaudeHookInstalledRow(preview: preview, scrollToActions: scrollToActions)
                }
            case .failed(let message, let snippet):
                ClaudeHookFailureRow(message: message, snippet: snippet)
            }
        }
        .font(Graphite.Typography.labelMD)
        .foregroundStyle(Graphite.textPrimary)
        .buttonStyle(.plain)
        .disabled(status.isBusy)
    }
}

private struct ClaudeHookFailureRow: View {
    @Environment(ClaudeHookStatus.self) private var status
    @State private var copyLabel = String(localized: "Copy snippet")
    let message: String
    let snippet: String

    var body: some View {
        VStack(alignment: .leading, spacing: Graphite.gapXS) {
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Graphite.gapMD) {
                Button(copyLabel) {
                    copyLabel = ClaudeHookControls.copySnippet(snippet, to: .general)
                        ? String(localized: "Copied")
                        : String(localized: "Copy failed. Retry")
                }
                Button("Try again") {
                    Task { await status.retry() }
                }
            }
            .frame(height: 24)
        }
    }
}

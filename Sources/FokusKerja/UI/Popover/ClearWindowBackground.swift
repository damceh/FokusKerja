import AppKit
import SwiftUI

/// The `.window` MenuBarExtra panel paints its own opaque chrome. Clearing it lets the
/// graphite glass shape (20pt continuous radius) define the popover silhouette.
struct ClearWindowBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { WindowClearingView() }
    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class WindowClearingView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            window.backgroundColor = .clear
            window.isOpaque = false
        }
    }
}

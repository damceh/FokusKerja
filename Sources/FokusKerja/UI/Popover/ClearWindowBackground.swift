import AppKit
import SwiftUI

/// Makes the `.window` MenuBarExtra panel a plain transparent canvas for the graphite glass,
/// and keeps the panel as tall as the SwiftUI content.
///
/// - The panel's frame view is clipped to the popover radius and its `NSVisualEffectView`
///   chrome (if any) is hidden.
/// - The window shadow is turned off. WindowServer computes it from the *rectangular* window,
///   so with rounded content it paints a rectangular halo and leaves a bright wedge in each
///   corner. `DESIGN.md` allows no drop shadows anyway; the hairline rim carries the edge.
/// - `MenuBarExtraWindow` fixes its size at first presentation and never follows later
///   content changes, so the height is applied here, keeping the top edge pinned under the
///   menu bar.
struct ClearWindowBackground: NSViewRepresentable {
    /// Height the SwiftUI content wants (its ideal height under `fixedSize`).
    let contentHeight: CGFloat

    func makeNSView(context: Context) -> NSView { WindowClearingView() }

    func updateNSView(_ nsView: NSView, context: Context) {
        guard let view = nsView as? WindowClearingView else { return }
        view.contentHeight = contentHeight
        view.syncWindowHeight()
    }

    private final class WindowClearingView: NSView {
        var contentHeight: CGFloat = 0

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            applyClearChrome()
            syncWindowHeight()
        }

        /// Re-applied on every layout in case AppKit rebuilds the frame view's layer.
        override func layout() {
            super.layout()
            applyClearChrome()
        }

        func syncWindowHeight() {
            guard let window, contentHeight > 0 else { return }
            let frame = window.frame
            let target = window.frameRect(forContentRect: NSRect(x: 0, y: 0, width: frame.width, height: contentHeight)).height
            guard abs(frame.height - target) > 0.5 else { return }
            window.setFrame(
                NSRect(x: frame.minX, y: frame.maxY - target, width: frame.width, height: target),
                display: true
            )
        }

        private func applyClearChrome() {
            guard let window else { return }
            window.backgroundColor = .clear
            window.isOpaque = false
            window.hasShadow = false

            guard let contentView = window.contentView, let frameView = contentView.superview else { return }
            for view in Self.systemEffectViews(in: frameView, excluding: contentView) {
                view.isHidden = true
            }
            frameView.wantsLayer = true
            frameView.layer?.cornerRadius = Graphite.popoverRadius
            frameView.layer?.cornerCurve = .continuous
            frameView.layer?.masksToBounds = true
        }

        /// Effect views owned by the window frame; SwiftUI's own content tree is left alone.
        private static func systemEffectViews(in root: NSView, excluding contentView: NSView) -> [NSVisualEffectView] {
            root.subviews.flatMap { subview -> [NSVisualEffectView] in
                guard subview !== contentView else { return [] }
                let nested = systemEffectViews(in: subview, excluding: contentView)
                return (subview as? NSVisualEffectView).map { [$0] + nested } ?? nested
            }
        }
    }
}

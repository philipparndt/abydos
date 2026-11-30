import AppKit
import AbydosKit

/// Zooms the window from a double-click on the empty title bar when AppKit
/// does not.
///
/// Under macOS 26 the gesture worked through the toolbar's flexible space and
/// nowhere else in the strip (see `TitlebarStatus` and
/// `TitlebarController.toolbarWillAddItem`). Under macOS 27.2 it is the other
/// way round: AppKit zooms from a double-click on an item's own view — the run
/// control, the capsule — and the flexible space between them, the empty
/// stretch everybody aims at, does nothing. Nothing in the app had changed.
/// Mapped 2026-11-30 with `--zoom-gesture click-x<n>` across the strip.
///
/// **Only when AppKit did nothing.** The app once zoomed from the strip itself
/// while AppKit also did — each double-click zoomed on the press and un-zoomed
/// on the release, the springback in `ColoredView`'s comment. So this does not
/// act on the gesture. It watches: from the second release it listens for the
/// window resizing, and a moment later, if nothing resized it, does what the
/// system setting says a double-click does. Where AppKit still handles the
/// gesture, it resizes first and this stands aside; where it does not, the
/// window is zoomed once. Either way, never twice.
@MainActor
final class TitlebarDoubleClick {
	private weak var window: NSWindow?
	private var monitor: Any?

	/// Longer than AppKit takes to start its own zoom, which posts the first
	/// resize at once, and short enough not to feel like a second step.
	private static let grace: TimeInterval = 0.12

	init(window: NSWindow) {
		self.window = window
		monitor = NSEvent.addLocalMonitorForEvents(matching: .leftMouseUp) { [weak self] event in
			MainActor.assumeIsolated { self?.saw(event) }
			return event
		}
	}

	func stop() {
		if let monitor { NSEvent.removeMonitor(monitor) }
		monitor = nil
	}

	private func saw(_ event: NSEvent) {
		guard event.clickCount == 2, let window, event.window === window,
			!window.styleMask.contains(.fullScreen),
			isEmptyTitleBar(event.locationInWindow, in: window)
		else { return }

		let before = window.frame
		let resized = Flag()
		let watching = NotificationCenter.default.addObserver(
			forName: NSWindow.didResizeNotification, object: window, queue: nil
		) { _ in resized.isSet = true }
		let wasMiniaturized = window.isMiniaturized
		DispatchQueue.main.asyncAfter(deadline: .now() + Self.grace) { [weak window] in
			NotificationCenter.default.removeObserver(watching)
			guard let window, !resized.isSet, window.frame == before,
				!window.isMiniaturized, !wasMiniaturized
			else { return }
			switch TitleBarDoubleClick.reading(.standard) {
			case .zoom: window.zoom(nil)
			case .minimize: window.miniaturize(nil)
			case .nothing: break
			}
		}
	}

	private final class Flag: @unchecked Sendable {
		var isSet = false
	}

	/// In the title bar's height, and on nothing that takes a click of its own:
	/// not the traffic lights, not a pill, not the run control, not the cross
	/// that clears the status.
	private func isEmptyTitleBar(_ point: NSPoint, in window: NSWindow) -> Bool {
		guard point.y >= window.contentLayoutRect.maxY, point.y <= window.frame.height else { return false }
		// The frame view, not the content view: the toolbar's views hang off it.
		let root = window.contentView?.superview ?? window.contentView
		var view = root?.hitTest(point)
		while let current = view {
			if current is NSControl || current is TitlebarMenuAnchor || current is TitlebarStatus {
				return false
			}
			view = current.superview
		}
		return true
	}
}

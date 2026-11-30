import Foundation

/// What a double-click on a window's title bar is set to do, in System
/// Settings ▸ Desktop & Dock.
///
/// Read by the app only when AppKit did nothing with the gesture itself, which
/// is what the empty stretch of Abydos's title bar came to under macOS 27: the
/// app has to do what the system would have done, and that is a setting, not
/// always a zoom.
public enum TitleBarDoubleClick: Equatable, Sendable {
	case zoom
	case minimize
	case nothing

	/// The setting as macOS keeps it in the global domain.
	///
	/// `AppleActionOnDoubleClick` is `Maximize`, `Fill`, `Minimize` or `None`;
	/// unset it means the system default, which zooms. The older boolean
	/// `AppleMiniaturizeOnDoubleClick` is what a machine that never touched the
	/// newer control may still carry.
	public static func reading(_ defaults: UserDefaults) -> TitleBarDoubleClick {
		switch defaults.string(forKey: "AppleActionOnDoubleClick") {
		case "Minimize": return .minimize
		case "None": return .nothing
		case .some: return .zoom
		case nil:
			return defaults.bool(forKey: "AppleMiniaturizeOnDoubleClick") ? .minimize : .zoom
		}
	}
}

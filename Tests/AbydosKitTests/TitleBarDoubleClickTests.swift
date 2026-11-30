import Foundation
import Testing
@testable import AbydosKit

/// The system setting the title bar's own double-click follows, read the way
/// macOS writes it.
struct TitleBarDoubleClickTests {
	@Test func unsetMeansZoom() {
		#expect(TitleBarDoubleClick.reading(TestDefaults.make()) == .zoom)
	}

	@Test func eachChoiceInSystemSettings() {
		let cases: [(String, TitleBarDoubleClick)] = [
			("Maximize", .zoom), ("Fill", .zoom), ("Minimize", .minimize), ("None", .nothing),
		]
		for (stored, expected) in cases {
			let defaults = TestDefaults.make()
			defaults.set(stored, forKey: "AppleActionOnDoubleClick")
			#expect(TitleBarDoubleClick.reading(defaults) == expected, "\(stored)")
		}
	}

	/// The older switch, on a machine that never set the newer one.
	@Test func theOlderMinimizeSwitch() {
		let defaults = TestDefaults.make()
		defaults.set(true, forKey: "AppleMiniaturizeOnDoubleClick")
		#expect(TitleBarDoubleClick.reading(defaults) == .minimize)
		defaults.set("Maximize", forKey: "AppleActionOnDoubleClick")
		#expect(TitleBarDoubleClick.reading(defaults) == .zoom)
	}
}

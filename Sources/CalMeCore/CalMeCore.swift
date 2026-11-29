import Foundation

public enum CalMeCore {
    public static let version = "0.1.0"

    /// This library's resources, found both in `swift test` and inside build/CalMe.app.
    public static var bundle: Bundle { resourceBundle(named: "CalMe_CalMeCore", fallback: .module) }

    /// SwiftPM's `Bundle.module` looks next to the executable, not in an .app's Contents/Resources,
    /// so the packaged app looks there first.
    public static func resourceBundle(named name: String, fallback: Bundle) -> Bundle {
        Bundle.main.url(forResource: name, withExtension: "bundle").flatMap(Bundle.init(url:)) ?? fallback
    }
}

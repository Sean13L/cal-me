import Foundation
import Synchronization

/// The app's date and time copy: "9 pm", "5:30 pm", "Sun 29", "Mon".
public enum TimeCopy {
    /// One formatter per pattern: building a DateFormatter is slow, and event blocks format times on every frame of
    /// a resize. (DateFormatter.string(from:) is thread-safe; the lock only guards the dictionary.)
    private static let formatters = Mutex<[String: DateFormatter]>([:])

    public static func format(_ date: Date, _ pattern: String) -> String {
        let f = formatters.withLock { cache in
            if let f = cache[pattern] { return f }
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = .autoupdatingCurrent
            f.amSymbol = "am"
            f.pmSymbol = "pm"
            f.dateFormat = pattern
            cache[pattern] = f
            return f
        }
        return f.string(from: date)
    }

    public static func time(_ d: Date) -> String {
        Calendar.current.component(.minute, from: d) == 0 ? format(d, "h a") : format(d, "h:mm a")
    }

    public static func dayHead(_ d: Date) -> String { format(d, "EEE d") }

    public static func shortDay(_ d: Date) -> String { format(d, "EEE") }
}

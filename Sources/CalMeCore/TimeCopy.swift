import Foundation

/// The app's date and time copy: "9 pm", "5:30 pm", "Sun 29", "Mon".
public enum TimeCopy {
    public static func format(_ date: Date, _ pattern: String) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        f.amSymbol = "am"
        f.pmSymbol = "pm"
        f.dateFormat = pattern
        return f.string(from: date)
    }

    public static func time(_ d: Date) -> String {
        Calendar.current.component(.minute, from: d) == 0 ? format(d, "h a") : format(d, "h:mm a")
    }

    public static func dayHead(_ d: Date) -> String { format(d, "EEE d") }

    public static func shortDay(_ d: Date) -> String { format(d, "EEE") }
}

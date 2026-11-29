import SwiftUI
import CalMeCore

/// Light = campus wayfinding (white ground, solid course plates); dark = Apple-native (system greys,
/// tinted events with a leading bar). Roles: red = graded only, accent = actions and selection.
enum Ink {
    static let ground = Color(light: "#F7F7F5", dark: "#1E1E1F")
    static let surface = Color(light: "#FFFFFF", dark: "#262628")
    static let surface2 = Color(light: "#EEEFF1", dark: "#3A3A3D")
    static let fg = Color(light: "#111418", dark: "#F2F2F3")
    static let muted = Color(light: "#5D6470", dark: "#9A9AA0")
    static let line = Color(light: "#E2E4E8", dark: "#3A3A3D")
    static let accent = Color(light: "#0B57D0", dark: "#0A84FF")
    static let red = Color(light: "#B3261E", dark: "#FF6B60")
    static let now = Color(light: "#E0362C", dark: "#FF453A")
    static let todayPill = Color(light: "#C4291F", dark: "#FF453A")
    /// Text on accent, red and today fills.
    static let onAccent = Color.white
    /// Text on solid course fills (light theme); tinted fills (dark) use fg.
    static let onFill = Color(hex: "#111418")
    // Kept names from the first look, remapped to the new roles.
    static var blue: Color { fg }
    static var green: Color { fg }
    static var amber: Color { accent }
    static let amberSoft = Color(light: "#E8F0FE", dark: "#1C2B44")

    static func lane(_ hex: String?) -> Color { hex.map { Color(hex: $0) } ?? muted }
}

extension Color {
    init(light: String, dark: String) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            NSColor(Color(hex: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light))
        })
    }

    init(hex: String) {
        let v = UInt64(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

extension Font {
    static func body(_ size: CGFloat, bold: Bool = false) -> Font { .system(size: size, weight: bold ? .semibold : .regular) }
    static func title(_ size: CGFloat) -> Font { .system(size: size, weight: .bold) }
}

/// Plain window ground (the whiteboard grid is gone in the new look).
struct WhiteboardBackground: View {
    var body: some View { Ink.ground.ignoresSafeArea() }
}

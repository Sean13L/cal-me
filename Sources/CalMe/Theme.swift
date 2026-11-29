import SwiftUI
import CalMeCore

/// The look, from Settings › Appearance: accent, graded-work colour, background tone and text size.
/// Each choice keeps a light and a dark value picked for AA contrast against its text.
struct Theme {
    struct Swatch: Identifiable { let id: String; let name: String; let light: String; let dark: String; var onDark = "#FFFFFF" }
    static let accents = [
        Swatch(id: "blue", name: "Blue", light: "#0B57D0", dark: "#0A84FF"),
        Swatch(id: "purple", name: "Purple", light: "#6B3FC9", dark: "#B884F5", onDark: "#14101C"),
        Swatch(id: "pink", name: "Pink", light: "#B0225F", dark: "#FF7BAC", onDark: "#1C1016"),
        Swatch(id: "orange", name: "Orange", light: "#A04C00", dark: "#FFA44A", onDark: "#1C140C"),
        Swatch(id: "green", name: "Green", light: "#1D6B38", dark: "#4BD47A", onDark: "#0C1A10"),
        Swatch(id: "teal", name: "Teal", light: "#00696B", dark: "#4CCFD6", onDark: "#0C1A1B"),
        Swatch(id: "graphite", name: "Graphite", light: "#3F454E", dark: "#C3C8D0", onDark: "#15171A"),
    ]
    /// Graded work only. Kept apart from the accent so "due and counts" always reads the same.
    static let gradedColors = [
        Swatch(id: "red", name: "Red", light: "#B3261E", dark: "#FF6B60"),
        Swatch(id: "orange", name: "Orange", light: "#9C4100", dark: "#FF9F45"),
        Swatch(id: "magenta", name: "Magenta", light: "#9C1A5A", dark: "#FF70B0"),
    ]
    /// ground, surface, surface2, line for light and dark.
    static let tones: [String: (name: String, light: [String], dark: [String])] = [
        "neutral": ("Neutral", ["#F7F7F5", "#FFFFFF", "#EEEFF1", "#E2E4E8"], ["#1E1E1F", "#262628", "#3A3A3D", "#3A3A3D"]),
        "warm": ("Warm paper", ["#F6F2EA", "#FFFDF8", "#EEE7DA", "#E4DCCC"], ["#1F1C19", "#292521", "#3D3832", "#3D3832"]),
        "cool": ("Cool slate", ["#F2F5F9", "#FFFFFF", "#E6ECF3", "#D9E1EB"], ["#191C21", "#22262D", "#343A44", "#343A44"]),
    ]
    static let toneOrder = ["neutral", "warm", "cool"]
    static let sizes: [(id: String, name: String, scale: CGFloat)] = [("small", "Small", 0.92), ("default", "Default", 1), ("large", "Large", 1.1)]

    var accent: Swatch
    var custom: String?
    var graded: Swatch
    var tone: (light: [String], dark: [String])
    var scale: CGFloat

    /// Read once at launch and again whenever Settings › Appearance changes.
    @MainActor static var current = Theme.load()

    static func load() -> Theme {
        let d = UserDefaults.standard
        let custom = d.string(forKey: "accentHex")
        return Theme(accent: accents.first { $0.id == d.string(forKey: "accent") } ?? accents[0],
                     custom: (custom?.isEmpty ?? true) ? nil : custom,
                     graded: gradedColors.first { $0.id == d.string(forKey: "graded") } ?? gradedColors[0],
                     tone: tones[d.string(forKey: "tone") ?? ""].map { ($0.light, $0.dark) } ?? (tones["neutral"]!.light, tones["neutral"]!.dark),
                     scale: sizes.first { $0.id == d.string(forKey: "textSize") }?.scale ?? 1)
    }
}

/// Colour roles: red = graded only, accent = actions, selection and today.
@MainActor enum Ink {
    private static var t: Theme { Theme.current }
    static var ground: Color { Color(light: t.tone.light[0], dark: t.tone.dark[0]) }
    static var surface: Color { Color(light: t.tone.light[1], dark: t.tone.dark[1]) }
    static var surface2: Color { Color(light: t.tone.light[2], dark: t.tone.dark[2]) }
    static var line: Color { Color(light: t.tone.light[3], dark: t.tone.dark[3]) }
    static let fg = Color(light: "#111418", dark: "#F2F2F3")
    static let muted = Color(light: "#5D6470", dark: "#9A9AA0")
    static var accent: Color { t.custom.map { Color(hex: $0) } ?? Color(light: t.accent.light, dark: t.accent.dark) }
    static var red: Color { Color(light: t.graded.light, dark: t.graded.dark) }
    static let now = Color(light: "#E0362C", dark: "#FF453A")
    static let todayPill = Color(light: "#C4291F", dark: "#FF453A")
    /// Text on accent, graded and today fills: white, or near-black on the light dark-mode accents.
    static var onAccent: Color {
        if let hex = t.custom { return Color(hex: Color.luminance(hex) > 0.45 ? "#111418" : "#FFFFFF") }
        return Color(light: "#FFFFFF", dark: t.accent.onDark)
    }
    /// Text on solid course fills (light theme); tinted fills (dark) use fg.
    static let onFill = Color(hex: "#111418")
    // Kept names from the first look, remapped to the new roles.
    static var blue: Color { fg }
    static var green: Color { fg }
    static var amber: Color { accent }
    /// The today / current-week wash.
    static var amberSoft: Color { accent.opacity(0.14) }

    static func lane(_ hex: String?) -> Color { hex.map { Color(hex: $0) } ?? muted }
}

extension Color {
    /// "#RRGGBB" in sRGB, for saving a picked colour.
    var hex: String {
        let c = NSColor(self).usingColorSpace(.sRGB) ?? .black
        return String(format: "#%02X%02X%02X", Int(c.redComponent * 255), Int(c.greenComponent * 255), Int(c.blueComponent * 255))
    }

    init(light: String, dark: String) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            NSColor(Color(hex: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light))
        })
    }

    /// Relative luminance of "#RRGGBB", 0 (black) to 1 (white).
    static func luminance(_ hex: String) -> Double {
        let v = UInt64(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        func lin(_ c: UInt64) -> Double { let x = Double(c) / 255; return x <= 0.03928 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin((v >> 16) & 0xFF) + 0.7152 * lin((v >> 8) & 0xFF) + 0.0722 * lin(v & 0xFF)
    }

    init(hex: String) {
        let v = UInt64(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

extension Font {
    @MainActor static func body(_ size: CGFloat, bold: Bool = false) -> Font { .system(size: size * Theme.current.scale, weight: bold ? .semibold : .regular) }
    @MainActor static func title(_ size: CGFloat) -> Font { .system(size: size * Theme.current.scale, weight: .bold) }
}

/// Plain window ground (the whiteboard grid is gone in the new look).
struct WhiteboardBackground: View {
    var body: some View { Ink.ground.ignoresSafeArea() }
}

import SwiftUI
import CoreText
import CalMeCore

/// The term-map whiteboard palette. Colour roles are binding: blue = week/day heads,
/// red = graded only, green = ticks only, amber = today and rollover only.
enum Ink {
    // Dark (term-map whiteboard) and light variants; the app follows the system appearance.
    static let ground = Color(light: "#EDF1F6", dark: "#0D1421")
    static let surface = Color(light: "#FFFFFF", dark: "#151E2F")
    static let surface2 = Color(light: "#E3E8F0", dark: "#1C273D")
    static let fg = Color(light: "#132036", dark: "#E4EAF4")
    static let muted = Color(light: "#56667E", dark: "#95A3B9")
    static let line = Color(light: "#CBD4E1", dark: "#2A3650")
    static let blue = Color(light: "#0A6C9A", dark: "#8FDBFB")
    static let red = Color(light: "#C4372B", dark: "#FF7266")
    static let green = Color(light: "#15793C", dark: "#8EF5A8")
    static let amber = Color(light: "#966000", dark: "#F5B84B")
    static let amberSoft = Color(light: "#FBEFD0", dark: "#443514")
    /// Text on red and amber fills.
    static let onAccent = Color(light: "#FFFFFF", dark: "#10151F")
    /// Text on course colour fills: always dark, the fills are light in both themes.
    static let onFill = Color(hex: "#10151F")
    static let grid = Color(light: "#132036", dark: "#8FDBFB").opacity(0.06)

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
    /// Patrick Hand: heads, ticks and red ink.
    static func hand(_ size: CGFloat) -> Font { .custom("PatrickHand-Regular", size: size) }
    /// Atkinson Hyperlegible: body text and times.
    static func body(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "AtkinsonHyperlegible-Bold" : "AtkinsonHyperlegible-Regular", size: size)
    }
}

enum Fonts {
    /// Registers the bundled OFL fonts for this process only.
    static func register() {
        let bundle = CalMeCore.resourceBundle(named: "CalMe_CalMe", fallback: .module)
        for name in ["PatrickHand-Regular", "AtkinsonHyperlegible-Regular", "AtkinsonHyperlegible-Bold"] {
            guard let url = bundle.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts")
                    ?? bundle.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

/// The dotted 32 pt whiteboard grid behind every view.
struct WhiteboardBackground: View {
    var body: some View {
        Canvas { ctx, size in
            var path = Path()
            stride(from: 0, through: size.width, by: 32).forEach { path.addRect(CGRect(x: $0, y: 0, width: 1, height: size.height)) }
            stride(from: 0, through: size.height, by: 32).forEach { path.addRect(CGRect(x: 0, y: $0, width: size.width, height: 1)) }
            ctx.fill(path, with: .color(Ink.grid))
        }
        .background(Ink.ground)
        .ignoresSafeArea()
    }
}

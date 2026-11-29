import SwiftUI
import CoreText
import CalMeCore

/// The term-map whiteboard palette. Colour roles are binding: blue = week/day heads,
/// red = graded only, green = ticks only, amber = today and rollover only.
enum Ink {
    static let ground = Color(hex: "#0D1421")
    static let surface = Color(hex: "#151E2F")
    static let surface2 = Color(hex: "#1C273D")
    static let fg = Color(hex: "#E4EAF4")
    static let muted = Color(hex: "#95A3B9")
    static let line = Color(hex: "#2A3650")
    static let blue = Color(hex: "#8FDBFB")
    static let red = Color(hex: "#FF7266")
    static let green = Color(hex: "#8EF5A8")
    static let amber = Color(hex: "#F5B84B")
    static let amberSoft = Color(hex: "#443514")
    static let onAccent = Color(hex: "#10151F")
    static let grid = Color(hex: "#8FDBFB").opacity(0.07)

    static func lane(_ hex: String?) -> Color { hex.map { Color(hex: $0) } ?? muted }
}

extension Color {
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

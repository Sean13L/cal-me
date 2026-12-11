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
    /// Dark-mode Liquid Glass for things that sit in front (cards, the content panel): darker than the glass behind.
    static let frontGlassTint = Color.black.opacity(0.35)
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

/// Window ground: the plain tone, or with Liquid Glass on, the desktop blurred through the window so glass has
/// something to refract. Reduce Transparency turns both back to solid by itself.
struct WhiteboardBackground: View {
    @AppStorage("glass") private var glass = false
    var body: some View {
        if glass { BehindWindowBlur().ignoresSafeArea() } else { Ink.ground.ignoresSafeArea() }
    }
}

private struct BehindWindowBlur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.blendingMode = .behindWindow
        v.material = .underWindowBackground
        v.state = .followsWindowActiveState
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
}

/// A panel or card's background: the solid surface, or in dark mode with Liquid Glass on, glass
/// (light mode keeps cards solid; it reads better there, with glass only on the floating panes).
private struct SurfaceBackground: ViewModifier {
    @AppStorage("glass") private var glass = false
    @Environment(\.colorScheme) private var scheme
    let radius: CGFloat
    let fill: Color?
    let tint: Color?
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        if glass && scheme == .dark {
            // Rounded cards are darker glass, so they stand off the glass behind them and their text reads;
            // full-bleed strips (radius 0: top bar, inspector) are that background glass and stay plain.
            let card = tint ?? (radius > 0 ? Ink.frontGlassTint : nil)
            content.glassEffect(card.map { Glass.regular.tint($0) } ?? .regular, in: shape)
        } else {
            content.background(shape.fill(fill ?? Ink.surface))
        }
    }
}

extension View {
    /// `fill` is the solid colour (default: the surface tone); `tint` colours the glass (for highlighted cards).
    func surface(_ radius: CGFloat = 0, fill: Color? = nil, tint: Color? = nil) -> some View {
        modifier(SurfaceBackground(radius: radius, fill: fill, tint: tint))
    }

    /// Liquid Glass for chrome only (sidebar, side panel), as macOS 26's own apps do: a rounded pane floating inset
    /// in the window. Content stays solid; Apple's guidance is no glass on content and no glass on glass.
    @ViewBuilder func glassPane(_ on: Bool, radius: CGFloat = 16) -> some View {
        // Tinted with the ground colour: frostier and calmer, so text on the pane reads in light and dark.
        if on { glassEffect(.regular.tint(Ink.ground.opacity(0.6)), in: RoundedRectangle(cornerRadius: radius)).padding(8) } else { self }
    }
}

/// Motion, after Apple's fluid-interface springs: critically damped (no overshoot) unless momentum earned a bounce.
/// Springs start from the on-screen value, so every one of these can be interrupted and reversed mid-flight.
enum Motion {
    /// Panels, sidebars, inline editors (damping 1.0, response 0.3).
    static let standard = Animation.spring(response: 0.3, dampingFraction: 1)
    /// Side panels sliding in and out: a touch quicker than standard, as they're opened many times a day.
    static let panel = Animation.spring(response: 0.22, dampingFraction: 1)
    /// Press and hover responses: fast enough to feel instant.
    static let quick = Animation.spring(response: 0.18, dampingFraction: 1)
    /// A tick landing: the one place a hint of bounce reads as physical.
    static let tick = Animation.spring(response: 0.25, dampingFraction: 0.7)

    /// Under Reduce Motion: no movement, only a short cross-fade.
    static func or(_ animation: Animation, reduce: Bool) -> Animation { reduce ? .easeOut(duration: 0.12) : animation }
}

/// Trackpad haptics for commits (a tick, a snap), fired on the same frame as the visual change.
@MainActor enum Haptics {
    static func tick() { NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now) }
}

/// A hover highlight for clickable rows: the pointer's arrival is the first moment of response on a Mac.
struct HoverHighlight: ViewModifier {
    var cornerRadius: CGFloat = 6
    @State private var hovering = false
    func body(content: Content) -> some View {
        content
            // An overlay, not a background, so it still shows on cards and pills with their own solid fill.
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).fill(Ink.fg.opacity(hovering ? 0.06 : 0)).allowsHitTesting(false))
            // Hover happens constantly: a quick 80 ms ease-out, not a spring.
            .onHover { h in withAnimation(.easeOut(duration: 0.08)) { hovering = h } }
    }
}

/// Inline panels open down from what opened them and close back up; under Reduce Motion they only fade.
struct PanelTransition: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        // A small 8 pt drop with a fade in; out is a quicker fade (exits faster than entrances).
        content.transition(reduceMotion ? .opacity : .asymmetric(
            insertion: .opacity.combined(with: .offset(y: -8)).animation(Motion.standard),
            removal: .opacity.animation(.easeOut(duration: 0.12))))
    }
}

extension View {
    func panelTransition() -> some View { modifier(PanelTransition()) }
    func hoverHighlight(_ cornerRadius: CGFloat = 6) -> some View { modifier(HoverHighlight(cornerRadius: cornerRadius)) }
}

/// The macOS sidebar material: content behind the window shows through, and Reduce Transparency makes it solid.
struct SidebarMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .sidebar; v.blendingMode = .behindWindow; v.state = .followsWindowActiveState
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
}

/// Press response for plain rows (sidebar items, linked headings, lines, links): a shade appears the moment the
/// pointer goes down, the way macOS lists respond. Buttons use InkButtonStyle's 0.97 scale instead.
struct RowPressStyle: ButtonStyle {
    var cornerRadius: CGFloat = 6
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay(RoundedRectangle(cornerRadius: cornerRadius).fill(Ink.fg.opacity(configuration.isPressed ? 0.1 : 0)).allowsHitTesting(false))
            .contentShape(Rectangle())
    }
}

/// Pills and chips: they shrink a touch on press-down, like InkButtonStyle, without its padding and fill.
struct PillPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Motion.quick, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == RowPressStyle {
    static var row: RowPressStyle { RowPressStyle() }
}

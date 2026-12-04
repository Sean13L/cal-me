import Foundation

/// Named sets of course and folder colours. New courses take the next colour; switching palettes recolours
/// lanes that use a palette colour, slot for slot, and leaves colours picked by hand alone.
/// Every colour keeps 4.5:1 contrast with the near-black text on a selected event.
public struct LanePalette: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let colors: [String]

    public static let all: [LanePalette] = [
        .init(id: "vivid", name: "Vivid", colors: ["#2FB872", "#F08A24", "#3D8BFF", "#F2547D", "#A66CF0", "#14B5C9", "#F5C11B", "#E8613C"]),
        .init(id: "soft", name: "Soft", colors: ["#7FB7A4", "#C9A98F", "#A9B4C9", "#D8A7B1", "#B7A6D9", "#9FC5D9", "#F2A65A", "#E6D47A"]),
        .init(id: "ocean", name: "Ocean", colors: ["#1FA2D6", "#25B79A", "#4F7DF2", "#3CC4E0", "#7A8CF5", "#2DBE6C", "#5AA9E6", "#45D0B8"]),
        .init(id: "sunset", name: "Sunset", colors: ["#F2603F", "#F59E2E", "#E84B8A", "#F7C531", "#C46BE0", "#FF7A6B", "#E8873A", "#F06AA8"]),
        .init(id: "earth", name: "Earth", colors: ["#6FA34A", "#C98A3D", "#B07A5A", "#8FA83C", "#D06A4E", "#4E9C8C", "#C7A23A", "#9C8A6A"]),
    ]
    public static let defaultID = "vivid"

    public static func named(_ id: String?) -> LanePalette { all.first { $0.id == id } ?? all.first { $0.id == defaultID }! }

    /// The same slot in `new` if `hex` is a colour of `old`; nil for a colour picked by hand.
    public static func remap(_ hex: String, from old: LanePalette, to new: LanePalette) -> String? {
        old.colors.firstIndex { $0.caseInsensitiveCompare(hex) == .orderedSame }.map { new.colors[$0 % new.colors.count] }
    }
}

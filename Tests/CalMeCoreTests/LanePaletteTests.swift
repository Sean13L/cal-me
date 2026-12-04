import Testing
@testable import CalMeCore

struct LanePaletteTests {
    @Test func remapsSlotForSlotAndLeavesHandPickedColoursAlone() {
        let soft = LanePalette.named("soft"), vivid = LanePalette.named("vivid")
        #expect(LanePalette.remap(soft.colors[2], from: soft, to: vivid) == vivid.colors[2])
        #expect(LanePalette.remap(soft.colors[2].lowercased(), from: soft, to: vivid) == vivid.colors[2])
        #expect(LanePalette.remap("#123456", from: soft, to: vivid) == nil)
    }

    @Test func unknownPaletteFallsBackToTheDefault() {
        #expect(LanePalette.named("nope").id == LanePalette.defaultID)
        #expect(LanePalette.named(nil).id == LanePalette.defaultID)
    }

    @Test func everyPaletteHasEightDistinctColours() {
        for p in LanePalette.all { #expect(Set(p.colors).count == 8, "\(p.name)") }
    }
}

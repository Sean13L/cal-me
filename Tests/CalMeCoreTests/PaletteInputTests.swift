import Testing
@testable import CalMeCore

struct PaletteInputTests {
    @Test func leadingChevronMeansCommandsOnly() {
        #expect(PaletteInput("> theme") == PaletteInput(text: "theme", commandsOnly: true))
        #expect(PaletteInput(">") == PaletteInput(text: "", commandsOnly: true))
        #expect(PaletteInput("  quiz 9 ") == PaletteInput(text: "quiz 9", commandsOnly: false))
        #expect(PaletteInput("a > b").commandsOnly == false)
    }

    @Test func questionsGoToAI() {
        #expect(PaletteInput("what's due this week").isQuestion)
        #expect(PaletteInput("Should I start A09 tonight").isQuestion)
        #expect(PaletteInput("free time tomorrow?").isQuestion)
        #expect(!PaletteInput("CS135 A10 tue 2pm").isQuestion)
        #expect(!PaletteInput("whatsapp mom").isQuestion)   // a question word must be a whole word
        #expect(!PaletteInput("> how").isQuestion)          // command mode never asks
    }

    @Test func recentSearchesAreNewestFirstDedupedAndCapped() {
        var list = ["quiz", "econ", "notes"]
        list = PaletteInput.pushRecent("ECON", into: list)
        #expect(list == ["ECON", "quiz", "notes"])
        for q in ["a", "b", "c", "d"] { list = PaletteInput.pushRecent(q, into: list) }
        #expect(list == ["d", "c", "b", "a", "ECON"])
        #expect(PaletteInput.pushRecent("   ", into: list) == list)
    }

    @Test func commandsMatchTitleOrKeywordsByEveryWord() {
        #expect(PaletteInput.matches("dark", title: "Appearance: Dark", keywords: "theme mode"))
        #expect(PaletteInput.matches("theme dark", title: "Appearance: Dark", keywords: "theme mode"))
        #expect(PaletteInput.matches("", title: "Go to Today", keywords: ""))
        #expect(!PaletteInput.matches("light", title: "Appearance: Dark", keywords: "theme mode"))
    }
}

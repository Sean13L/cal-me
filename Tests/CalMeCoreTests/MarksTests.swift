import Testing
@testable import CalMeCore

@MainActor struct MarksTests {
    @Test func movesTheMarkAndKeepsLateFlagsInStep() {
        let m = Marks()
        let a = m.flag("a")
        m.show("a")
        #expect(a.on)
        m.show("b")
        #expect(!a.on)
        #expect(m.flag("b").on) // made after the mark landed: starts on
        m.show(Set(["a", "c"]))
        #expect(a.on && m.isOn("c") && !m.isOn("b"))
        m.show(nil)
        #expect(!m.isOn("a") && !m.isOn("c"))
    }
}

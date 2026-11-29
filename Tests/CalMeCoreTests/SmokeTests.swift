import Testing
@testable import CalMeCore

@Test func versionIsSet() {
    #expect(CalMeCore.version == "0.1.0")
}

@Test func seedResourceFound() {
    #expect(CalMeCore.bundle.url(forResource: "fall2026", withExtension: "json") != nil)
}

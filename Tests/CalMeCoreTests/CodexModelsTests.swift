import Testing
import Foundation
@testable import CalMeCore

struct CodexModelsTests {
    @Test func readsListedModelsAndTheirEfforts() {
        let json = #"""
        {"fetched_at": "x", "models": [
          {"slug": "gpt-a", "visibility": "list", "supported_reasoning_levels": [{"effort": "low"}, {"effort": "high"}]},
          {"slug": "gpt-hidden", "visibility": "hide", "supported_reasoning_levels": []},
          {"slug": "gpt-b", "visibility": "list"}
        ]}
        """#
        #expect(CodexModels.parse(Data(json.utf8)) == [
            .init(slug: "gpt-a", efforts: ["low", "high"]),
            .init(slug: "gpt-b", efforts: []),
        ])
    }

    @Test func brokenOrMissingCatalogGivesNoModels() {
        #expect(CodexModels.parse(Data("not json".utf8)).isEmpty)
        #expect(CodexModels.parse(Data(#"{"models": 3}"#.utf8)).isEmpty)
        #expect(CodexModels.load(home: URL(fileURLWithPath: "/nonexistent")).isEmpty)
    }
}

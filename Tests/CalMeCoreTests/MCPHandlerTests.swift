import Testing
import Foundation
@testable import CalMeCore

private func parse(_ s: String?) -> [String: Any] {
    (s.flatMap { try? JSONSerialization.jsonObject(with: Data($0.utf8)) as? [String: Any] }) ?? [:]
}

@MainActor
struct MCPHandlerTests {
    func handler(_ store: PlannerStore, mode: ToolMode = .apply, onPropose: @escaping (ProposedChange) -> Void = { _ in }) -> MCPHandler {
        MCPHandler(tools: AssistantTools(store: store, classes: FakeClasses(), now: { d("2026-11-29 11:00") }), mode: mode, onPropose: onPropose)
    }

    @Test func initializeEchoesVersion() async throws {
        let out = parse(await handler(try emptyStore()).handle(line: #"{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"test","version":"1"}}}"#))
        let result = out["result"] as? [String: Any]
        #expect(out["id"] as? Int == 1)
        #expect(result?["protocolVersion"] as? String == "2025-06-18")
        #expect((result?["serverInfo"] as? [String: Any])?["name"] as? String == "calme")
        #expect((result?["capabilities"] as? [String: Any])?["tools"] != nil)
    }

    @Test func toolsListHasEightTools() async throws {
        let out = parse(await handler(try emptyStore()).handle(line: #"{"jsonrpc":"2.0","id":2,"method":"tools/list"}"#))
        #expect(((out["result"] as? [String: Any])?["tools"] as? [Any])?.count == 8)
    }

    @Test func callReturnsTextContent() async throws {
        let out = parse(await handler(try seededStore()).handle(line: #"{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"get_day","arguments":{"date":"2026-11-30"}}}"#))
        let result = out["result"] as? [String: Any]
        let content = result?["content"] as? [[String: Any]]
        #expect(result?["isError"] as? Bool == false)
        #expect(content?.first?["type"] as? String == "text")
        #expect((content?.first?["text"] as? String)?.contains("Quiz 9") == true)
    }

    @Test func proposeModeCallsOnPropose() async throws {
        let store = try emptyStore()
        let item = addItem(store, "CS135 A09", due: "2026-11-30")
        var proposed: [ProposedChange] = []
        let h = handler(store, mode: .propose) { proposed.append($0) }
        let line = #"{"jsonrpc":"2.0","id":4,"method":"tools/call","params":{"name":"complete_item","arguments":{"id":"\#(item.id.uuidString)"}}}"#
        let text = ((parse(await h.handle(line: line))["result"] as? [String: Any])?["content"] as? [[String: Any]])?.first?["text"] as? String
        #expect(proposed.count == 1)
        #expect(text?.hasPrefix("Proposed: Tick off \"CS135 A09\".") == true)
        #expect(!item.isDone)
    }

    @Test func modeLineSwitchesToPropose() async throws {
        let store = try emptyStore()
        let item = addItem(store, "CS135 A09", due: "2026-11-30")
        var proposed = 0
        let h = handler(store) { _ in proposed += 1 }
        #expect(await h.handle(line: #"{"calme_mode":"propose"}"#) == nil)
        _ = await h.handle(line: #"{"jsonrpc":"2.0","id":5,"method":"tools/call","params":{"name":"complete_item","arguments":{"id":"\#(item.id.uuidString)"}}}"#)
        #expect(proposed == 1)
        #expect(!item.isDone)
    }

    @Test func toolErrorIsReportedNotThrown() async throws {
        let out = parse(await handler(try emptyStore()).handle(line: #"{"jsonrpc":"2.0","id":6,"method":"tools/call","params":{"name":"get_day","arguments":{"date":"soon"}}}"#))
        let result = out["result"] as? [String: Any]
        #expect(result?["isError"] as? Bool == true)
    }

    @Test func unknownMethodIs32601() async throws {
        let out = parse(await handler(try emptyStore()).handle(line: #"{"jsonrpc":"2.0","id":7,"method":"resources/list"}"#))
        #expect((out["error"] as? [String: Any])?["code"] as? Int == -32601)
    }

    @Test func notificationReturnsNil() async throws {
        #expect(await handler(try emptyStore()).handle(line: #"{"jsonrpc":"2.0","method":"notifications/initialized"}"#) == nil)
    }

    @Test func garbageIsParseError() async throws {
        let out = parse(await handler(try emptyStore()).handle(line: "not json"))
        #expect((out["error"] as? [String: Any])?["code"] as? Int == -32700)
    }
}

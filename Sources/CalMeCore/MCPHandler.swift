import Foundation

/// Newline-delimited JSON-RPC 2.0 for the Model Context Protocol, one handler per connection.
/// External AI clients apply changes directly (their own tool-permission prompt is the approval);
/// connections that open with {"calme_mode":"propose"} (CalMe's own panel) only propose.
@MainActor public final class MCPHandler {
    private let tools: AssistantTools
    private var mode: ToolMode
    private let onPropose: (ProposedChange) -> Void
    private let onWrite: () -> Void

    public init(tools: AssistantTools, mode: ToolMode, onPropose: @escaping (ProposedChange) -> Void,
                onWrite: @escaping () -> Void = {}) {
        self.tools = tools; self.mode = mode; self.onPropose = onPropose; self.onWrite = onWrite
    }

    /// Returns the response line, or nil for notifications and the mode line.
    public func handle(line: String) async -> String? {
        guard let data = line.data(using: .utf8),
              let msg = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return reply(id: NSNull(), error: (-32700, "Parse error"))
        }
        if let m = msg["calme_mode"] as? String {
            mode = m == "propose" ? .propose : .apply
            return nil
        }
        guard let method = msg["method"] as? String else { return reply(id: msg["id"] ?? NSNull(), error: (-32600, "Invalid request")) }
        guard let id = msg["id"], !(id is NSNull) else { return nil } // notification

        switch method {
        case "initialize":
            let params = msg["params"] as? [String: Any]
            return reply(id: id, result: [
                "protocolVersion": params?["protocolVersion"] as? String ?? "2025-06-18",
                "capabilities": ["tools": [String: Any]()],
                "serverInfo": ["name": "calme", "version": CalMeCore.version],
                "instructions": "CalMe is the user's local planner: their classes, term map, tasks and graded work. Dates are local; use YYYY-MM-DD.",
            ])
        case "ping":
            return reply(id: id, result: [String: Any]())
        case "tools/list":
            return reply(id: id, result: ["tools": tools.specs()])
        case "tools/call":
            let params = msg["params"] as? [String: Any] ?? [:]
            let name = params["name"] as? String ?? ""
            let args = (try? JSONSerialization.data(withJSONObject: params["arguments"] ?? [String: Any]())) ?? Data()
            do {
                switch try await tools.call(name, arguments: args, mode: mode) {
                case .result(let data):
                    if AssistantTools.writeTools.contains(name) { onWrite() }
                    return reply(id: id, result: content(String(decoding: data, as: UTF8.self), isError: false))
                case .proposed(let change):
                    onPropose(change)
                    return reply(id: id, result: content("Proposed: \(change.summary). Waiting for the user to approve it in CalMe.", isError: false))
                }
            } catch {
                return reply(id: id, result: content(error.localizedDescription, isError: true))
            }
        default:
            return reply(id: id, error: (-32601, "Method not found: \(method)"))
        }
    }

    private func content(_ text: String, isError: Bool) -> [String: Any] {
        ["content": [["type": "text", "text": text]], "isError": isError]
    }

    private func reply(id: Any, result: [String: Any]) -> String {
        encode(["jsonrpc": "2.0", "id": id, "result": result])
    }

    private func reply(id: Any, error: (Int, String)) -> String {
        encode(["jsonrpc": "2.0", "id": id, "error": ["code": error.0, "message": error.1]])
    }

    private func encode(_ o: [String: Any]) -> String {
        (try? JSONSerialization.data(withJSONObject: o)).map { String(decoding: $0, as: UTF8.self) } ?? "{}"
    }
}

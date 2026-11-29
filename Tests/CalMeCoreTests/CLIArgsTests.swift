import Testing
import Foundation
@testable import CalMeCore

struct CLIArgsTests {
    @Test func claudeArgsRestrictTools() {
        let a = CLIArgs.claude(prompt: "plan my day", mcpConfigPath: "/tmp/calme.json")
        #expect(a.first == "-p")
        let allowed = a.firstIndex(of: "--allowedTools")!
        #expect(a[allowed + 1] == "mcp__calme__*")
        #expect(a.contains("--strict-mcp-config"))
        let tools = a.firstIndex(of: "--tools")!
        #expect(a[tools + 1] == "") // no built-in tools: no shell, no files
    }

    @Test func configUsesProposeRelay() throws {
        let data = CLIArgs.mcpConfigJSON(relayPath: "/Apps/CalMe.app/Contents/MacOS/calme-mcp")
        let o = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        let calme = (o["mcpServers"] as! [String: Any])["calme"] as! [String: Any]
        #expect(calme["command"] as? String == "/Apps/CalMe.app/Contents/MacOS/calme-mcp")
        #expect(calme["args"] as? [String] == ["--propose"])
    }

    @Test func promptNotShellJoined() {
        let evil = "hi\"; rm -rf ~; echo \""
        #expect(CLIArgs.claude(prompt: evil, mcpConfigPath: "/tmp/c.json").contains(evil))
        #expect(CLIArgs.codex(prompt: evil, relayPath: "/r").last == evil)
    }

    @Test func codexUsesReadOnlySandboxAndProposeRelay() {
        let a = CLIArgs.codex(prompt: "x", relayPath: "/r/calme-mcp")
        #expect(a.first == "exec")
        #expect(a[a.firstIndex(of: "--sandbox")! + 1] == "read-only")
        #expect(a.contains("mcp_servers.calme.command=\"/r/calme-mcp\""))
        #expect(a.contains("mcp_servers.calme.args=[\"--propose\"]"))
        #expect(a.contains("mcp_servers.calme.default_tools_approval_mode=\"approve\""))
    }

    @Test func modelEffortAndStreaming() {
        let a = CLIArgs.claude(prompt: "x", mcpConfigPath: "/c.json", model: "opus", effort: "high", stream: true)
        #expect(a[a.firstIndex(of: "--model")! + 1] == "opus" && a[a.firstIndex(of: "--effort")! + 1] == "high")
        #expect(a[a.firstIndex(of: "--output-format")! + 1] == "stream-json" && a.contains("--include-partial-messages"))
        #expect(!CLIArgs.claude(prompt: "x", mcpConfigPath: "/c.json", model: "default").contains("--model"))
        let c = CLIArgs.codex(prompt: "x", relayPath: "/r", model: "gpt-5", effort: "low")
        #expect(c.last == "x" && c.contains("model_reasoning_effort=\"low\"") && c[c.firstIndex(of: "-m")! + 1] == "gpt-5")
        #expect(CLIArgs.ollama(model: "") == ["run", "llama3.2"])
    }

    @Test func readsClaudeStream() {
        #expect(ClaudeStream.parse(#"{"type":"stream_event","event":{"type":"content_block_delta","delta":{"type":"text_delta","text":"Hi"}}}"#) == .text("Hi"))
        #expect(ClaudeStream.parse(#"{"type":"result","is_error":false,"result":"Hi there"}"#) == .result("Hi there"))
        #expect(ClaudeStream.parse(#"{"type":"result","is_error":true,"result":"Not logged in"}"#) == .error("Not logged in"))
        #expect(ClaudeStream.parse(#"{"type":"system","subtype":"init"}"#) == nil)
        #expect(ClaudeStream.parse("not json") == nil)
    }
}

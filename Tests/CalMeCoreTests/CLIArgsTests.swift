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
    }
}

import Foundation

/// Argument arrays for the AI command-line tools Sean already has. Always passed to `Process` as
/// arrays (never through a shell), so a prompt can't inject commands.
public enum CLIArgs {
    /// Claude Code, limited to CalMe's tools: no built-in tools (no shell, no files), only the calme MCP server.
    public static func claude(prompt: String, mcpConfigPath: String) -> [String] {
        ["-p", prompt,
         "--output-format", "text",
         "--mcp-config", mcpConfigPath, "--strict-mcp-config",
         "--tools", "",
         "--allowedTools", "mcp__calme__*",
         "--no-session-persistence"]
    }

    /// MCP config pointing at the relay in propose mode, so changes wait for Sean's approval.
    public static func mcpConfigJSON(relayPath: String) -> Data {
        let o: [String: Any] = ["mcpServers": ["calme": ["command": relayPath, "args": ["--propose"]]]]
        return (try? JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])) ?? Data()
    }

    /// Codex in a read-only sandbox with the calme MCP server added for this run only.
    public static func codex(prompt: String, relayPath: String) -> [String] {
        ["exec", "--skip-git-repo-check", "--ephemeral",
         "--sandbox", "read-only",
         "-c", "mcp_servers.calme.command=\"\(relayPath)\"",
         "-c", "mcp_servers.calme.args=[\"--propose\"]",
         prompt]
    }
}

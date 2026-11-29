import Foundation

/// Argument arrays for the AI command-line tools Sean already has. Always passed to `Process` as
/// arrays (never through a shell), so a prompt can't inject commands.
public enum CLIArgs {
    /// Claude Code, limited to CalMe's tools: no built-in tools (no shell, no files), only the calme MCP server.
    /// With `stream`, replies arrive as stream-json lines (read with `ClaudeStream`) so text shows as it's written.
    public static func claude(prompt: String, mcpConfigPath: String, model: String? = nil, effort: String? = nil, stream: Bool = false) -> [String] {
        var a = ["-p", prompt,
                 "--mcp-config", mcpConfigPath, "--strict-mcp-config",
                 "--tools", "",
                 "--allowedTools", "mcp__calme__*",
                 "--setting-sources", "", // ignore the user's own hooks and settings for this run
                 "--no-session-persistence"]
        a += stream ? ["--output-format", "stream-json", "--verbose", "--include-partial-messages"] : ["--output-format", "text"]
        if let model, !model.isEmpty, model != "default" { a += ["--model", model] }
        if let effort, !effort.isEmpty { a += ["--effort", effort] }
        return a
    }

    /// MCP config pointing at the relay in propose mode, so changes wait for Sean's approval.
    public static func mcpConfigJSON(relayPath: String) -> Data {
        let o: [String: Any] = ["mcpServers": ["calme": ["command": relayPath, "args": ["--propose"]]]]
        return (try? JSONSerialization.data(withJSONObject: o, options: [.sortedKeys])) ?? Data()
    }

    /// Codex in a read-only sandbox with the calme MCP server added for this run only.
    public static func codex(prompt: String, relayPath: String, model: String? = nil, effort: String? = nil) -> [String] {
        var a = ["exec", "--skip-git-repo-check", "--ephemeral",
                 "--sandbox", "read-only",
                 "-c", "mcp_servers.calme.command=\"\(relayPath)\"",
                 "-c", "mcp_servers.calme.args=[\"--propose\"]",
                 // `codex exec` can't show approval prompts, so it refused every calme tool. Approving them is safe:
                 // the relay is in propose mode, so any change still waits for Sean's Apply in CalMe.
                 "-c", "mcp_servers.calme.default_tools_approval_mode=\"approve\""]
        if let model, !model.isEmpty { a += ["-m", model] }
        if let effort, !effort.isEmpty { a += ["-c", "model_reasoning_effort=\"\(effort)\""] }
        return a + [prompt]
    }

    /// Gemini CLI: text out. It gets a snapshot of the planner in the prompt instead of tools, so it can read but not change.
    public static func gemini(prompt: String, model: String? = nil) -> [String] {
        var a = ["-p", prompt, "-o", "text"]
        if let model, !model.isEmpty { a += ["-m", model] }
        return a
    }

    /// Ollama, fully offline; the prompt goes on stdin. Like Gemini it reads a snapshot and can't change anything.
    public static func ollama(model: String) -> [String] { ["run", model.isEmpty ? "llama3.2" : model] }
}

/// Reads Claude Code's stream-json output line by line.
public enum ClaudeStream {
    public enum Event: Equatable { case text(String), result(String), error(String) }

    public static func parse(_ line: String) -> Event? {
        guard let o = (try? JSONSerialization.jsonObject(with: Data(line.utf8))) as? [String: Any] else { return nil }
        switch o["type"] as? String {
        case "stream_event":
            let event = o["event"] as? [String: Any]
            let delta = event?["delta"] as? [String: Any]
            if event?["type"] as? String == "content_block_delta", delta?["type"] as? String == "text_delta", let t = delta?["text"] as? String { return .text(t) }
            return nil
        case "result":
            if o["is_error"] as? Bool == true { return .error(o["result"] as? String ?? "Claude Code stopped with an error.") }
            return .result(o["result"] as? String ?? "")
        default:
            return nil
        }
    }
}

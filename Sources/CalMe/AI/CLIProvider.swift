import Foundation
import AppKit
import CalMeCore

/// An AI command-line tool the user already has and is signed in to, run as a child process with their own
/// login (no API keys in CalMe), the way ListeNote does. Claude Code and Codex reach the planner and calendar
/// through CalMe's tools in propose mode; Gemini and Ollama get a read-only snapshot in the prompt.
struct CLIProvider: AIProvider {
    enum Kind: String, CaseIterable, Identifiable {
        case claude, codex, gemini, ollama
        var id: Self { self }
        var label: String {
            switch self { case .claude: "Claude Code"; case .codex: "Codex (ChatGPT)"; case .gemini: "Gemini CLI"; case .ollama: "Ollama (offline)" }
        }
        var install: URL {
            let s: String = switch self {
            case .claude: "https://claude.com/claude-code"
            case .codex: "https://developers.openai.com/codex/cli"
            case .gemini: "https://github.com/google-gemini/gemini-cli"
            case .ollama: "https://ollama.com"
            }
            return URL(string: s)!
        }
        /// Can use CalMe's tools (read everything, propose changes); the others read a snapshot only.
        var hasTools: Bool { self == .claude || self == .codex }
        /// Models offered in Settings; "" means the tool's own default. Free text is allowed too.
        var models: [String] {
            switch self {
            case .claude: ["", "opus", "sonnet", "haiku"]
            case .codex: [""] + CodexModels.load().map(\.slug) // Codex's own catalog, so new models show up by themselves
            case .gemini: ["", "gemini-2.5-pro", "gemini-2.5-flash"]
            case .ollama: ["llama3.2", "qwen3", "gemma3"]
            }
        }
        var efforts: [String] {
            switch self {
            case .claude: return ["", "low", "medium", "high", "xhigh", "max"]
            case .codex: // the picked model's levels, else the first model's (they differ per model)
                let models = CodexModels.load()
                let levels = (models.first { $0.slug == model } ?? models.first)?.efforts ?? ["low", "medium", "high"]
                return [""] + levels
            default: return []
            }
        }
        /// The tool's own sign-in, opened in Terminal. Fixed per tool; nothing from the app goes into it.
        var signIn: [String]? {
            switch self { case .claude: ["auth", "login"]; case .codex: ["login"]; case .gemini: []; case .ollama: nil }
        }
        var model: String { UserDefaults.standard.string(forKey: "ai.\(rawValue).model") ?? (self == .ollama ? "llama3.2" : "") }
        var effort: String { UserDefaults.standard.string(forKey: "ai.\(rawValue).effort") ?? "" }
    }

    let kind: Kind
    let executable: String
    let model: AppModel

    var name: String { kind.label }

    static func locate(_ kind: Kind) -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidates = ["\(home)/.local/bin/\(kind.rawValue)", "/opt/homebrew/bin/\(kind.rawValue)",
                          "/usr/local/bin/\(kind.rawValue)", "\(home)/.npm-global/bin/\(kind.rawValue)",
                          "/Applications/Ollama.app/Contents/Resources/\(kind.rawValue)"]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    static var relayPath: String {
        Bundle.main.executableURL!.deletingLastPathComponent().appending(path: "calme-mcp").path
    }

    func respond(to prompt: String, context: String) async throws -> String {
        try await respond(to: prompt, context: context, onText: nil)
    }

    func respond(to prompt: String, context: String, onText: (@MainActor (String) -> Void)?) async throws -> String {
        var full = context + "\n\n" + prompt
        if !kind.hasTools {
            let snapshot = await model.planSnapshot()
            full = context + "\n\nYou can't change anything; you can only read this snapshot of the planner and calendar (JSON):\n"
                + snapshot + "\n\n" + prompt
        }
        let work = FileManager.default.temporaryDirectory.appending(path: "calme-ai-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: work) }

        let arguments: [String]
        var stdin: String?
        switch kind {
        case .claude:
            let config = work.appending(path: "calme-mcp.json")
            try CLIArgs.mcpConfigJSON(relayPath: Self.relayPath).write(to: config)
            arguments = CLIArgs.claude(prompt: full, mcpConfigPath: config.path, model: kind.model, effort: kind.effort, stream: true)
        case .codex:
            arguments = CLIArgs.codex(prompt: full, relayPath: Self.relayPath, model: kind.model, effort: kind.effort)
        case .gemini:
            arguments = CLIArgs.gemini(prompt: full, model: kind.model)
        case .ollama:
            arguments = CLIArgs.ollama(model: kind.model); stdin = full
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.currentDirectoryURL = work // an empty folder: no project files for the tool to pick up
        process.environment = Self.environment
        let out = Pipe()
        // stderr goes to a file: Codex logs a lot there, and an undrained pipe would stall it forever.
        let errURL = work.appending(path: "stderr.log")
        FileManager.default.createFile(atPath: errURL.path, contents: nil)
        let errFile = try FileHandle(forWritingTo: errURL)
        defer { try? errFile.close() }
        process.standardOutput = out
        process.standardError = errFile
        let input = Pipe()
        process.standardInput = stdin == nil ? FileHandle.nullDevice : input

        return try await withTaskCancellationHandler {
            try process.run()
            if let stdin { input.fileHandleForWriting.write(Data(stdin.utf8)); try? input.fileHandleForWriting.close() }
            var text = ""
            if kind == .claude {
                // stream-json: show text as it arrives, take the final result at the end.
                var streamed = ""
                for try await line in out.fileHandleForReading.bytes.lines {
                    switch ClaudeStream.parse(line) {
                    case .text(let t)?: streamed += t; if let onText { await onText(streamed) }
                    case .result(let r)?: text = r
                    case .error(let e)?: throw NSError(domain: "CalMe", code: 1, userInfo: [NSLocalizedDescriptionKey: e])
                    case nil: break
                    }
                }
                if text.isEmpty { text = streamed }
            } else {
                let data = try await Task.detached { out.fileHandleForReading.readDataToEndOfFile() }.value
                text = String(decoding: data, as: UTF8.self)
            }
            process.waitUntilExit()
            text = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard process.terminationStatus == 0 else {
                let detail = (try? String(contentsOf: errURL, encoding: .utf8)) ?? ""
                throw NSError(domain: "CalMe", code: Int(process.terminationStatus), userInfo: [
                    NSLocalizedDescriptionKey: "\(name) stopped with an error. \(detail.split(separator: "\n").last ?? "")"])
            }
            return text.isEmpty ? "(\(name) had no reply.)" : text
        } onCancel: {
            if process.isRunning { process.terminate() }
        }
    }

    /// GUI apps start with a minimal PATH; the tools (and the node they may run on) live in the usual bin folders.
    static var environment: [String: String] {
        var env = ProcessInfo.processInfo.environment
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        env["PATH"] = ["\(home)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin", "\(home)/.npm-global/bin", env["PATH"] ?? "/usr/bin:/bin"]
            .joined(separator: ":")
        return env
    }

    // MARK: Status and sign-in

    struct Status { var installed: Bool; var signedIn: Bool?; var detail: String }

    /// Whether the tool is installed and signed in. Only yes/no and a short label come back, never the account.
    static func status(_ kind: Kind) async -> Status {
        guard let bin = locate(kind) else { return Status(installed: false, signedIn: false, detail: "Not installed") }
        switch kind {
        case .claude:
            let out = await run(bin, ["auth", "status", "--json"])
            let json = out.firstIndex(of: "{").flatMap { try? JSONSerialization.jsonObject(with: Data(out[$0...].utf8)) as? [String: Any] }
            let yes = json?["loggedIn"] as? Bool == true
            return Status(installed: true, signedIn: yes, detail: yes ? (json?["authMethod"] as? String == "claude.ai" ? "Signed in with your Claude subscription" : "Signed in") : "Not signed in")
        case .codex:
            let out = await run(bin, ["login", "status"])
            let yes = out.localizedCaseInsensitiveContains("logged in") && !out.localizedCaseInsensitiveContains("not logged in")
            return Status(installed: true, signedIn: yes, detail: yes ? (out.localizedCaseInsensitiveContains("chatgpt") ? "Signed in with ChatGPT" : "Signed in") : "Not signed in")
        case .ollama:
            let out = await run(bin, ["list"])
            let yes = out.contains("NAME")
            return Status(installed: true, signedIn: yes, detail: yes ? "Running" : "Not running. Open the Ollama app.")
        case .gemini:
            return Status(installed: true, signedIn: nil, detail: "Installed")
        }
    }

    private static func run(_ bin: String, _ args: [String]) async -> String {
        await Task.detached {
            let p = Process()
            p.executableURL = URL(fileURLWithPath: bin)
            p.arguments = args
            p.environment = environment
            let pipe = Pipe()
            p.standardOutput = pipe; p.standardError = pipe; p.standardInput = FileHandle.nullDevice
            guard (try? p.run()) != nil else { return "" }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            p.waitUntilExit()
            return String(decoding: data, as: UTF8.self)
        }.value
    }

    /// Opens the tool's own sign-in in Terminal (it finishes in the browser).
    static func openSignIn(_ kind: Kind) {
        guard let bin = locate(kind), let args = kind.signIn else { return }
        let command = ([bin] + args).map { "'" + $0.replacingOccurrences(of: "'", with: "'\\''") + "'" }.joined(separator: " ")
        let script = "tell application \"Terminal\"\nactivate\ndo script \"\(command.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\""))\"\nend tell"
        NSAppleScript(source: script)?.executeAndReturnError(nil)
    }
}

import Foundation
import CalMeCore

/// Claude Code or Codex, run with Sean's existing login. CalMe's relay is their only planner access,
/// in propose mode; Claude gets no built-in tools and Codex runs in a read-only sandbox.
struct CLIProvider: AIProvider {
    enum Kind: String, CaseIterable { case claude, codex }
    let kind: Kind
    let executable: String

    var name: String { kind == .claude ? "Claude Code" : "Codex" }

    static func locate(_ kind: Kind) -> String? {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidates = ["\(home)/.local/bin/\(kind.rawValue)", "/opt/homebrew/bin/\(kind.rawValue)",
                          "/usr/local/bin/\(kind.rawValue)", "\(home)/.npm-global/bin/\(kind.rawValue)"]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    static var relayPath: String {
        Bundle.main.executableURL!.deletingLastPathComponent().appending(path: "calme-mcp").path
    }

    func respond(to prompt: String, context: String) async throws -> String {
        let full = context + "\n\n" + prompt
        let work = FileManager.default.temporaryDirectory.appending(path: "calme-ai-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: work) }

        let arguments: [String]
        switch kind {
        case .claude:
            let config = work.appending(path: "calme-mcp.json")
            try CLIArgs.mcpConfigJSON(relayPath: Self.relayPath).write(to: config)
            arguments = CLIArgs.claude(prompt: full, mcpConfigPath: config.path)
        case .codex:
            arguments = CLIArgs.codex(prompt: full, relayPath: Self.relayPath)
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.currentDirectoryURL = work // an empty folder: no project files for the CLI to pick up
        let out = Pipe(), err = Pipe()
        process.standardOutput = out
        process.standardError = err
        process.standardInput = FileHandle.nullDevice

        return try await withTaskCancellationHandler {
            try process.run()
            let data = try await Task.detached { out.fileHandleForReading.readDataToEndOfFile() }.value
            process.waitUntilExit()
            let text = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            guard process.terminationStatus == 0 else {
                let detail = String(decoding: err.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
                throw NSError(domain: "CalMe", code: Int(process.terminationStatus), userInfo: [
                    NSLocalizedDescriptionKey: "\(name) stopped with an error. \(detail.split(separator: "\n").last ?? "")"])
            }
            return text.isEmpty ? "(\(name) had no reply.)" : text
        } onCancel: {
            process.terminate()
        }
    }
}

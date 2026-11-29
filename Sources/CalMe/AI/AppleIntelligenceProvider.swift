import Foundation
import FoundationModels
import CalMeCore

/// Apple's on-device model, with CalMe's tools registered natively. Nothing to install, nothing leaves the Mac.
struct AppleIntelligenceProvider: AIProvider {
    let name = "Apple Intelligence"
    let model: AppModel

    static var isAvailable: Bool { SystemLanguageModel.default.availability == .available }

    func respond(to prompt: String, context: String) async throws -> String {
        let tools = await MainActor.run { Self.makeTools(model) }
        let session = LanguageModelSession(tools: tools, instructions: context)
        return try await session.respond(to: prompt).content
    }

    @MainActor static func makeTools(_ model: AppModel) -> [CalMeTool] {
        model.tools.specs().compactMap { spec in
            guard let name = spec["name"] as? String, let description = spec["description"] as? String,
                  let input = spec["inputSchema"] as? [String: Any],
                  let schema = try? schema(name: name, input: input) else { return nil }
            return CalMeTool(name: name, description: description, parameters: schema, model: model)
        }
    }

    /// Builds a generation schema from a tool's JSON input schema (strings, integers, string enums).
    static func schema(name: String, input: [String: Any]) throws -> GenerationSchema {
        let props = input["properties"] as? [String: [String: Any]] ?? [:]
        let required = Set(input["required"] as? [String] ?? [])
        let properties = props.keys.sorted().map { key -> DynamicGenerationSchema.Property in
            let p = props[key]!
            let s: DynamicGenerationSchema
            if let values = p["enum"] as? [String] {
                s = DynamicGenerationSchema(name: "\(name)_\(key)", anyOf: values)
            } else if p["type"] as? String == "integer" {
                s = DynamicGenerationSchema(type: Int.self)
            } else {
                s = DynamicGenerationSchema(type: String.self)
            }
            return .init(name: key, description: p["description"] as? String, schema: s, isOptional: !required.contains(key))
        }
        return try GenerationSchema(root: DynamicGenerationSchema(name: name, properties: properties), dependencies: [])
    }
}

/// One CalMe tool as a FoundationModels tool. Arguments arrive as generated JSON and go through
/// the same validated AssistantTools path the MCP clients use.
struct CalMeTool: Tool {
    let name: String
    let description: String
    let parameters: GenerationSchema
    let model: AppModel

    func call(arguments: GeneratedContent) async throws -> String {
        await model.toolText(name, json: arguments.jsonString)
    }
}

extension AppModel: @unchecked Sendable {}

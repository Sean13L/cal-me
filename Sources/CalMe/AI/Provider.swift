import Foundation
import CalMeCore

/// An AI Sean already has. Every provider reaches the planner only through CalMe's tools, in propose mode.
protocol AIProvider: Sendable {
    var name: String { get }
    func respond(to prompt: String, context: String) async throws -> String
    /// Same, calling `onText` with the reply so far as it streams (providers that can't stream answer once).
    func respond(to prompt: String, context: String, onText: (@MainActor (String) -> Void)?) async throws -> String
}

extension AIProvider {
    func respond(to prompt: String, context: String, onText: (@MainActor (String) -> Void)?) async throws -> String {
        try await respond(to: prompt, context: context)
    }
}

enum AIProviders {
    /// The providers available on this Mac right now, Apple Intelligence first.
    @MainActor static func available(model: AppModel) -> [any AIProvider] {
        var out: [any AIProvider] = []
        if AppleIntelligenceProvider.isAvailable { out.append(AppleIntelligenceProvider(model: model)) }
        for kind in CLIProvider.Kind.allCases {
            if let path = CLIProvider.locate(kind) { out.append(CLIProvider(kind: kind, executable: path, model: model)) }
        }
        // The one picked last time (Settings › AI apps or the Ask AI picker) comes first.
        if let pick = UserDefaults.standard.string(forKey: "ai.provider"), let i = out.firstIndex(where: { $0.name == pick }) {
            out.insert(out.remove(at: i), at: 0)
        }
        return out
    }

    /// Prepended to every prompt so the model knows when "tomorrow" is.
    @MainActor static func context(model: AppModel) -> String {
        let now = Date()
        let week = model.term.map { t in "week \(t.calendar.weekIndex(of: now)) of \(t.name)" } ?? "this week"
        let weekLabel = TermCalendar(start: model.store.weekInterval(of: now).start, readingWeek: -1, examWeek: -1).weekLabel(0)
        return """
        Today is \(TimeCopy.format(now, "EEEE, MMMM d, yyyy")), \(TimeCopy.time(now)). This week is \(weekLabel) (\(week)).
        You are the assistant inside CalMe, the user's local planner. Read their planner and Apple Calendar with the calme tools:
        get_day for one day, list_events for any range or to search event titles, list_items for tasks and graded work.
        Any change you make is only proposed: the user approves it in CalMe. Say briefly what you proposed and why.
        Keep answers short and concrete. Dates are local; use YYYY-MM-DD.
        """
    }
}

/// Runs a tool for an AI provider in propose mode and returns text the model can read.
extension AppModel {
    func toolText(_ name: String, json: String) async -> String {
        do {
            switch try await tools.call(name, arguments: Data(json.utf8), mode: .propose) {
            case .result(let data): return String(decoding: data, as: UTF8.self)
            case .proposed(let change):
                pendingProposals.append(change)
                return "Proposed: \(change.summary). Waiting for your approval."
            }
        } catch {
            return "Error: \(error.localizedDescription)"
        }
    }

    func apply(_ change: ProposedChange) async -> String? {
        do {
            _ = try await tools.apply(change)
            pendingProposals.removeAll { $0.id == change.id }
            store.context.undoManager?.setActionName(change.summary)
            changed()
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}

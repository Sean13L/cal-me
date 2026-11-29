import SwiftUI
import CalMeCore

/// The assistant panel (⇧⌘A): pick an AI you already have, ask, then Apply or Dismiss what it proposes.
struct AIPanel: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var providers: [any AIProvider] = []
    @State private var selected = 0
    @State private var prompt = ""
    @State private var transcript: [(you: Bool, text: String)] = []
    @State private var working: Task<Void, Never>?
    @State private var applyError = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Ask AI").font(.title(20)).foregroundStyle(Ink.blue)
                Spacer()
                if !providers.isEmpty {
                    Picker("AI", selection: $selected) {
                        ForEach(providers.indices, id: \.self) { Text(providers[$0].name).tag($0) }
                    }
                    .fixedSize()
                }
                Button("Close") { working?.cancel(); dismiss() }.buttonStyle(InkButtonStyle()).keyboardShortcut(.cancelAction)
            }

            if providers.isEmpty {
                Text("No AI found. Install Claude Code or Codex, or turn on Apple Intelligence in System Settings.")
                    .font(.body(14)).foregroundStyle(Ink.muted)
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        if transcript.isEmpty {
                            Text("Try \"plan tomorrow around my classes, I need 2 h for A09\" or \"what's left for MATH 137 before the final?\"")
                                .font(.body(14)).foregroundStyle(Ink.muted)
                        }
                        ForEach(transcript.indices, id: \.self) { i in
                            let line = transcript[i]
                            Text(line.text)
                                .font(line.you ? .body(15, bold: true) : .body(15))
                                .foregroundStyle(line.you ? Ink.blue : Ink.fg)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        if working != nil {
                            HStack { ProgressView().controlSize(.small); Text("\(providers[selected].name) is thinking…").foregroundStyle(Ink.muted) }
                        }
                    }
                }
                proposals
                HStack {
                    TextField("Ask about your schedule, or ask it to plan something", text: $prompt, axis: .vertical)
                        .textFieldStyle(.roundedBorder).font(.body(15)).lineLimit(1...4)
                        .onSubmit(send)
                    Button("Send", action: send).buttonStyle(InkButtonStyle(primary: true))
                        .disabled(working != nil || prompt.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .padding(20)
        .frame(width: 560, height: 620)
        .background(WhiteboardBackground())
        .foregroundStyle(Ink.fg)
        .onAppear { providers = AIProviders.available(model: model) }
        .onDisappear { working?.cancel() }
    }

    @ViewBuilder private var proposals: some View {
        if !model.pendingProposals.isEmpty {
            RailCard(title: "Waiting for your OK", amber: true) {
                ForEach(model.pendingProposals) { change in
                    HStack {
                        Text(change.summary).font(.body(14)).frame(maxWidth: .infinity, alignment: .leading)
                        Button("Apply") {
                            Task { applyError = await model.apply(change) ?? "" }
                        }
                        .buttonStyle(InkButtonStyle(primary: true))
                        Button("Dismiss") { model.pendingProposals.removeAll { $0.id == change.id } }
                            .buttonStyle(InkButtonStyle())
                    }
                }
                if !applyError.isEmpty { Text(applyError).font(.body(13)).foregroundStyle(Ink.red) }
            }
        }
    }

    private func send() {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, working == nil, providers.indices.contains(selected) else { return }
        let provider = providers[selected]
        let context = AIProviders.context(model: model)
        transcript.append((true, text))
        prompt = ""
        working = Task {
            do {
                let reply = try await provider.respond(to: text, context: context)
                transcript.append((false, reply))
            } catch is CancellationError {
                transcript.append((false, "Stopped."))
            } catch {
                transcript.append((false, error.localizedDescription))
            }
            working = nil
        }
    }
}

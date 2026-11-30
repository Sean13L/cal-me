import SwiftUI
import CalMeCore

/// The assistant panel (⇧⌘A): pick an AI you already have, ask, then Apply or Dismiss what it proposes.
struct AIPanel: View {
    @Environment(AppModel.self) private var model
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
                    .onChange(of: selected) { UserDefaults.standard.set(providers[selected].name, forKey: "ai.provider") }
                }
                Button { model.settingsFocus = "AI apps"; model.page = .settings } label: { Image(systemName: "slider.horizontal.3") }
                    .buttonStyle(InkButtonStyle()).help("AI apps: sign in, models and effort (Settings)")
                    .accessibilityLabel("AI settings")
                if working != nil { Button("Stop") { working?.cancel(); working = nil }.buttonStyle(InkButtonStyle()) }
            }

            if let p = providers[safe: selected] as? CLIProvider, !p.kind.hasTools {
                Text("\(p.name) reads a snapshot of your next two weeks; it can't propose changes. Claude Code, Codex or Apple Intelligence can.")
                    .font(.body(12)).foregroundStyle(Ink.muted)
            }
            if providers.isEmpty {
                Text("No AI found. Install Claude Code, Codex, Gemini CLI or Ollama (Settings › AI apps), or turn on Apple Intelligence in System Settings.")
                    .font(.body(14)).foregroundStyle(Ink.muted)
                Spacer()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        if transcript.isEmpty {
                            Text("Try \"plan tomorrow around my classes, I need 2 h for my essay\" or \"what's left in my calculus course before the final?\"")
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
                            HStack { ProgressView().controlSize(.small); Text("\(providers[selected].name) is working…").foregroundStyle(Ink.muted) }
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(WhiteboardBackground())
        .foregroundStyle(Ink.fg)
        .onAppear { providers = AIProviders.available(model: model); takePendingAsk() }
        .onChange(of: model.pendingAsk) { takePendingAsk() }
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
        transcript.append((false, ""))
        let reply = transcript.count - 1
        prompt = ""
        working = Task {
            do {
                // Streams into the reply line as it's written (Claude Code); others fill it at the end.
                let answer = try await provider.respond(to: text, context: context) { partial in
                    if transcript.indices.contains(reply) { transcript[reply].text = partial }
                }
                transcript[reply].text = answer
            } catch is CancellationError {
                transcript[reply].text += transcript[reply].text.isEmpty ? "Stopped." : " (stopped)"
            } catch {
                transcript[reply].text = error.localizedDescription
            }
            working = nil
        }
    }

    /// A question handed over from Today, a course page or ⌘K.
    private func takePendingAsk() {
        guard let ask = model.pendingAsk, !providers.isEmpty else { return }
        model.pendingAsk = nil
        prompt = ask
        send()
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

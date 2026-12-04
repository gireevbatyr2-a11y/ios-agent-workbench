import SwiftUI

private struct ChatLine: Identifiable {
    let id = UUID()
    let role: Role
    let text: String
    let source: String?

    enum Role { case user, assistant }
}

struct ChatView: View {
    @EnvironmentObject private var appState: AppState
    @State private var messages: [ChatLine] = []
    @State private var prompt = ""
    @State private var isSending = false
    private let router = ProviderRouter()

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Picker("Режим", selection: $appState.mode) {
                    ForEach(InferenceMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)
                .padding(.top, 12)

                if appState.mode == .onDevice {
                    localModeNotice
                } else {
                    providerModeNotice
                }

                if messages.isEmpty {
                    EmptyStateView(
                        symbol: "sparkles",
                        title: "Чат с ИИ",
                        detail: appState.mode == .onDevice
                            ? "Локальный запуск подключается. Сейчас выбери режим «Облако» или добавь модель в Настройках."
                            : "Подключи сервис в Настройках и напиши вопрос."
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(messages) { message in
                                MessageBubble(message: message)
                            }
                        }
                        .padding()
                    }
                }

                HStack(alignment: .bottom, spacing: 10) {
                    TextField("Напиши запрос…", text: $prompt)
                        .textFieldStyle(.roundedBorder)
                        .disabled(isSending || appState.mode == .onDevice)
                        .onSubmit(send)
                    Button(action: send) {
                        if isSending {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.title2)
                        }
                    }
                    .disabled(prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending || appState.mode == .onDevice)
                    .accessibilityLabel("Отправить")
                }
                .padding()
            }
            .navigationTitle("Чат")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }

    private var localModeNotice: some View {
        HStack(spacing: 8) {
            Image(systemName: "iphone").foregroundColor(.indigo)
            Text(appState.localModels.models.isEmpty
                 ? "На устройстве · модель не добавлена"
                 : "На устройстве · запуск модели пока готовится")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal)
        .padding(.top, 10)
    }

    private var providerModeNotice: some View {
        HStack(spacing: 8) {
            Image(systemName: "arrow.triangle.branch").foregroundColor(.indigo)
            Text("Если у сервиса закончится лимит, попробую следующий подключённый")
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal)
        .padding(.top, 10)
    }

    private func send() {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isSending, appState.mode == .providers else { return }
        prompt = ""
        let conversation = messages.map { line in
            ConversationTurn(role: line.role == .user ? "user" : "assistant", text: line.text)
        } + [ConversationTurn(role: "user", text: text)]
        messages.append(ChatLine(role: .user, text: text, source: nil))
        isSending = true

        Task {
            do {
                let reply = try await router.reply(to: conversation)
                messages.append(ChatLine(role: .assistant, text: reply.text, source: "Ответ через \(reply.providerName)"))
            } catch {
                messages.append(ChatLine(role: .assistant, text: error.localizedDescription, source: nil))
            }
            isSending = false
        }
    }
}

private struct MessageBubble: View {
    let message: ChatLine

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 42) }
            VStack(alignment: .leading, spacing: 6) {
                Text(message.text)
                    .foregroundColor(message.role == .user ? .white : .primary)
                    .fixedSize(horizontal: false, vertical: true)
                if let source = message.source {
                    Text(source)
                        .font(.caption2)
                        .foregroundColor(message.role == .user ? .white.opacity(0.75) : .secondary)
                }
            }
            .padding(12)
            .background(message.role == .user ? Color.accentColor : Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            if message.role == .assistant { Spacer(minLength: 42) }
        }
    }
}

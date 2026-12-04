import SwiftUI

struct AgentsView: View {
    @EnvironmentObject private var appState: AppState
    @State private var taskText = ""
    @State private var reports: [AgentRunResult] = []
    @State private var errorMessage: String?
    @State private var runStatus: String?
    @State private var isRunning = false
    @State private var worker: Task<Void, Never>?

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    overview
                    modeNotice
                    taskComposer
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundColor(.red)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.red.opacity(0.08))
                            .cornerRadius(12)
                    }
                    if let runStatus {
                        Text(runStatus)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    if !reports.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Ход команды")
                                .font(.title3.weight(.semibold))
                            ForEach(reports) { report in
                                resultCard(report)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Агенты")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
        .onDisappear { worker?.cancel() }
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Команда из четырёх ролей", systemImage: "person.3")
                .font(.headline)
            Text("Координатор → специалист → критик → редактор. Каждый этап видит предыдущие результаты, а провайдер при исчерпании лимита может переключиться на следующий подключённый.")
                .font(.subheadline)
                .foregroundColor(.secondary)
            Text("Один запуск — минимум 4 API-запроса. Сервисы могут учитывать их по своим тарифам.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }

    private var modeNotice: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: appState.mode == .providers ? "arrow.triangle.branch" : "iphone")
                .foregroundColor(.indigo)
            Text(appState.mode == .providers
                 ? "Запросы идут к настроенным облачным API. У команды пока нет доступа к интернет-поиску или файлам устройства."
                 : "Локальный движок ещё не подключён. Переключи чат на режим провайдеров, чтобы запустить команду.")
                .font(.footnote)
                .foregroundColor(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.indigo.opacity(0.08))
        .cornerRadius(12)
    }

    private var taskComposer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Задача")
                .font(.headline)
            TextEditor(text: $taskText)
                .frame(minHeight: 120)
                .padding(8)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.secondary.opacity(0.2)))
                .disabled(isRunning)
            HStack {
                if isRunning {
                    Button("Остановить", role: .destructive) { worker?.cancel() }
                } else {
                    Button(action: runTeam) {
                        Label("Запустить команду", systemImage: "play.fill")
                    }
                    .disabled(taskText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || appState.mode != .providers)
                }
                Spacer()
                if isRunning {
                    ProgressView()
                    Text("\(reports.count)/\(AgentRole.pipeline.count)")
                        .font(.caption.monospacedDigit())
                        .foregroundColor(.secondary)
                }
            }
        }
    }

    private func resultCard(_ result: AgentRunResult) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(result.sequence). \(result.roleName)")
                    .font(.headline)
                Spacer()
                Text(result.providerName)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Text(result.text)
                .font(.body)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(14)
    }

    private func runTeam() {
        let request = taskText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !request.isEmpty, !isRunning, appState.mode == .providers else { return }
        reports = []
        errorMessage = nil
        runStatus = nil
        isRunning = true
        worker = Task {
            do {
                try await AgentOrchestrator().run(task: request) { report in
                    self.reports.append(report)
                }
                self.runStatus = "Команда завершила работу."
            } catch is CancellationError {
                self.runStatus = "Запуск остановлен."
            } catch {
                self.errorMessage = error.localizedDescription
            }
            self.isRunning = false
            self.worker = nil
        }
    }
}

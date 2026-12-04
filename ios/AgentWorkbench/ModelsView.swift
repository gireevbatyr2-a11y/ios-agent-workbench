import SwiftUI
import UniformTypeIdentifiers

struct ModelsView: View {
    @EnvironmentObject private var appState: AppState
    @State private var isImporterPresented = false
    @State private var keyDrafts: [String: String] = [:]
    @State private var keyStatus: String?
    private let vault = KeychainVault()

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Локальные модели")) {
                    Button {
                        isImporterPresented = true
                    } label: {
                        Label("Импортировать GGUF из Файлов", systemImage: "square.and.arrow.down")
                    }
                    ForEach(appState.localModels.models) { model in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(model.name).font(.headline)
                            Text(model.sizeLabel + " · GGUF")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    Text("Эта сборка умеет импортировать и хранить GGUF. Запуск локальной генерации подключается следующим этапом.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("Облачные провайдеры")) {
                    Text("Ключи хранятся в Keychain только на этом iPhone. При автопереходе следующий подключённый сервис получит весь контекст беседы. Бесплатные лимиты и возможная оплата определяются настройками аккаунта у самого провайдера.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    ForEach(ProviderDefinition.all) { provider in
                        providerRow(provider)
                    }
                    if let keyStatus {
                        Text(keyStatus)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Модели")
        }
        .navigationViewStyle(.stack)
        .fileImporter(isPresented: $isImporterPresented, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                do {
                    try appState.localModels.importModel(from: url)
                } catch {
                    appState.localModels.statusMessage = error.localizedDescription
                }
            case .failure(let error):
                appState.localModels.statusMessage = error.localizedDescription
            }
        }
        .onAppear { appState.localModels.reload() }
    }

    private func providerRow(_ provider: ProviderDefinition) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(provider.name).font(.headline)
                Spacer()
                Text(vault.hasKey(for: provider.id) ? "Подключён" : "Нужен ключ")
                    .font(.caption.weight(.medium))
                    .foregroundColor(vault.hasKey(for: provider.id) ? .green : .secondary)
            }
            Text(provider.description)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(provider.freeAccessNote)
                .font(.caption2)
                .foregroundColor(.secondary)
            SecureField("API-ключ", text: keyBinding(for: provider.id))
                .textContentType(.password)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            HStack {
                Button("Сохранить ключ") { saveKey(for: provider.id) }
                    .disabled(keyDrafts[provider.id, default: ""].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if vault.hasKey(for: provider.id) {
                    Button("Отключить", role: .destructive) { deleteKey(for: provider.id) }
                }
                Spacer()
                Link("Создать ключ", destination: provider.keyPage)
                    .font(.caption)
            }
        }
        .padding(.vertical, 6)
    }

    private func keyBinding(for id: String) -> Binding<String> {
        Binding(
            get: { keyDrafts[id, default: ""] },
            set: { keyDrafts[id] = $0 }
        )
    }

    private func saveKey(for id: String) {
        do {
            try vault.save(keyDrafts[id, default: ""].trimmingCharacters(in: .whitespacesAndNewlines), for: id)
            keyDrafts[id] = ""
            keyStatus = "Ключ сохранён в Keychain этого устройства."
        } catch {
            keyStatus = error.localizedDescription
        }
    }

    private func deleteKey(for id: String) {
        do {
            try vault.delete(for: id)
            keyStatus = "Ключ удалён с этого устройства."
        } catch {
            keyStatus = error.localizedDescription
        }
    }
}

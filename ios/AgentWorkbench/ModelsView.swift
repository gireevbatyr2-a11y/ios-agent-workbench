import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState
    private let vault = KeychainVault()

    private var connectedProviderCount: Int {
        ProviderDefinition.all.filter { $0.isConnected(using: vault) }.count
    }

    var body: some View {
        NavigationView {
            List {
                Section("Модели") {
                    NavigationLink(destination: LocalModelsView()) {
                        HStack {
                            Label("На устройстве", systemImage: "iphone")
                            Spacer()
                            Text(appState.localModels.models.isEmpty ? "Не добавлена" : "\(appState.localModels.models.count) добавлено")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    NavigationLink(destination: ProviderListView()) {
                        HStack {
                            Label("Облачные сервисы", systemImage: "cloud")
                            Spacer()
                            Text(connectedProviderCount == 0 ? "Не подключены" : "\(connectedProviderCount) подключено")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                Section("Приложение") {
                    NavigationLink(destination: GitHubView()) {
                        Label("Сборки приложения", systemImage: "arrow.down.circle")
                    }
                }
                Section {
                    Text("Ключи сервисов можно создать у самих провайдеров. Приложение не получает и не хранит чужие ключи.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Настройки")
        }
        .navigationViewStyle(.stack)
    }
}

private struct LocalModelsView: View {
    @EnvironmentObject private var appState: AppState
    @State private var isImporterPresented = false

    var body: some View {
        List {
            Section {
                Button {
                    isImporterPresented = true
                } label: {
                    Label("Добавить модель из Файлов", systemImage: "plus.circle")
                }
                ForEach(appState.localModels.models) { model in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(model.name)
                            Text(model.sizeLabel + " · GGUF")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                }
            } header: {
                Text("Модель на устройстве")
            } footer: {
                Text("Файл останется на iPhone. Запуск локальной модели подключается отдельно.")
            }
            if let status = appState.localModels.statusMessage {
                Section {
                    Text(status)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("На устройстве")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $isImporterPresented) {
            DocumentPicker(
                contentTypes: [.item],
                allowsMultipleSelection: false,
                onPick: { result in
                    switch result {
                    case .success(let urls):
                        guard let url = urls.first else {
                            appState.localModels.statusMessage = "Файл не выбран. Выбери модель .gguf в «Файлах»."
                            return
                        }
                        do {
                            try appState.localModels.importModel(from: url)
                        } catch {
                            appState.localModels.statusMessage = error.localizedDescription
                        }
                    case .failure(let error):
                        appState.localModels.statusMessage = error.localizedDescription
                    }
                },
                onDismiss: { isImporterPresented = false }
            )
        }
        .onAppear { appState.localModels.reload() }
    }
}

private struct ProviderListView: View {
    private let vault = KeychainVault()

    var body: some View {
        List {
            ForEach(ProviderDefinition.all) { provider in
                let connected = provider.isConnected(using: vault)
                let hasCredentials = provider.hasCredentials(using: vault)
                NavigationLink(destination: ProviderDetailView(provider: provider)) {
                    HStack(spacing: 12) {
                        Image(systemName: "cloud")
                            .foregroundColor(.accentColor)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(provider.name)
                                .foregroundColor(.primary)
                            Text(provider.description)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                        Spacer()
                        Text(connected ? "Подключён" : (hasCredentials ? "Проверь $0" : "Добавить"))
                            .font(.caption)
                            .foregroundColor(connected ? .green : .secondary)
                    }
                    .padding(.vertical, 3)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Облачные сервисы")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ProviderDetailView: View {
    let provider: ProviderDefinition
    @State private var keyDraft = ""
    @State private var accountIDDraft = ""
    @State private var freeAccountConfirmed = false
    @State private var message: String?
    @State private var isConnected = false
    private let vault = KeychainVault()

    var body: some View {
        Form {
            Section {
                Text(provider.description)
                Text(provider.freeAccessNote)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            Section("Подключение") {
                if provider.requiresAccountID {
                    TextField("Account ID Cloudflare", text: $accountIDDraft)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Link("Открыть Cloudflare Dashboard", destination: URL(string: "https://dash.cloudflare.com/")!)
                }
                if provider.requiresFreeAccountConfirmation {
                    Toggle("Использовать только бесплатную квоту", isOn: $freeAccountConfirmed)
                        .onChange(of: freeAccountConfirmed) { confirmed in
                            UserDefaults.standard.set(confirmed, forKey: provider.freeAccountConfirmationKey)
                            isConnected = provider.isConnected(using: vault)
                        }
                    Text("Подтверди, что платное списание отключено у провайдера. Пока переключатель выключен, запросы туда не отправляются.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                SecureField("Вставь API-ключ или токен", text: $keyDraft)
                    .textContentType(.password)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Сохранить на этом iPhone", action: saveKey)
                    .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (provider.requiresAccountID && accountIDDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) || (provider.requiresFreeAccountConfirmation && !freeAccountConfirmed))
                Link("Получить ключ у провайдера", destination: provider.keyPage)
                if provider.hasCredentials(using: vault) {
                    Button("Отключить сервис", role: .destructive, action: deleteKey)
                }
            }
            Section {
                Text("Приложение не видит настройки биллинга. Переключай бесплатный маршрут только после проверки, что провайдер не спишет деньги.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            if let message {
                Section {
                    Text(message)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
        }
        .navigationTitle(provider.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            freeAccountConfirmed = !provider.requiresFreeAccountConfirmation || UserDefaults.standard.bool(forKey: provider.freeAccountConfirmationKey)
            isConnected = provider.isConnected(using: vault)
            if provider.requiresAccountID {
                accountIDDraft = (try? vault.read(for: provider.accountIDKey)) ?? ""
            }
        }
    }

    private func saveKey() {
        guard !provider.requiresFreeAccountConfirmation || freeAccountConfirmed else {
            message = "Сначала подтверди, что платных списаний не будет."
            return
        }
        do {
            if provider.requiresFreeAccountConfirmation {
                UserDefaults.standard.set(true, forKey: provider.freeAccountConfirmationKey)
            }
            try vault.save(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines), for: provider.id)
            if provider.requiresAccountID {
                try vault.save(accountIDDraft.trimmingCharacters(in: .whitespacesAndNewlines), for: provider.accountIDKey)
            }
            keyDraft = ""
            isConnected = true
            message = "Сервис подключён. Ключ хранится в защищённом хранилище iOS."
        } catch {
            message = error.localizedDescription
        }
    }

    private func deleteKey() {
        do {
            try vault.delete(for: provider.id)
            if provider.requiresAccountID {
                try vault.delete(for: provider.accountIDKey)
            }
            UserDefaults.standard.removeObject(forKey: provider.freeAccountConfirmationKey)
            freeAccountConfirmed = false
            isConnected = false
            message = "Сервис отключён."
        } catch {
            message = error.localizedDescription
        }
    }
}

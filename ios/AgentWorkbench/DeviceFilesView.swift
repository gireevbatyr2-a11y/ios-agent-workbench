import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct DeviceFilesView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var browser = DeviceFileBrowser()
    @State private var isImporterPresented = false

    var body: some View {
        List {
            Section {
                Button {
                    isImporterPresented = true
                } label: {
                    Label("Выбрать файл", systemImage: "doc.badge.plus")
                }
                .buttonStyle(.plain)

                Button(action: openInFilza) {
                    Label("Открыть Filza", systemImage: "arrow.up.right.square")
                }
                .buttonStyle(.plain)
            } footer: {
                Text("Приложение получает доступ только к файлу, который ты выберешь. Просмотр ограничен текстовыми файлами до 256 КБ.")
            }

            Section {
                Label("Безопасный режим", systemImage: "hand.raised")
                    .foregroundColor(.primary)
                Text("Ничего не сканируется и не меняется автоматически. Чтобы отдать выбранный текст ИИ, нажми «В агенты», затем подтверди передачу в облако.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }

            Section {
                Link("Официальная страница Filza для TrollStore", destination: URL(string: "https://www.tigisoftware.com/default?p=439")!)
                Text("Некоторые версии Filza не поддерживают открытие по ссылке из других приложений.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }

            if let statusMessage = browser.statusMessage {
                Section {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Файлы")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $isImporterPresented, allowedContentTypes: [.data], allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                browser.importDocument(url)
            case .failure(let error):
                browser.errorMessage = error.localizedDescription
            }
        }
        .sheet(item: $browser.preview) { preview in
            NavigationView {
                ScrollView {
                    Text(preview.content)
                        .font(.system(.footnote, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                .navigationTitle(preview.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Закрыть") { browser.preview = nil }
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("В агенты") {
                            appState.deviceAttachment = AgentFileAttachment(path: preview.name, content: preview.content)
                            browser.preview = nil
                            browser.statusMessage = "Файл прикреплён. Передача начнётся только после отдельного подтверждения задачи."
                        }
                    }
                }
            }
            .navigationViewStyle(.stack)
        }
        .alert("Не удалось открыть файл", isPresented: Binding(
            get: { browser.errorMessage != nil },
            set: { if !$0 { browser.errorMessage = nil } }
        )) {
            Button("Понятно", role: .cancel) { browser.errorMessage = nil }
        } message: {
            Text(browser.errorMessage ?? "")
        }
    }

    private func openInFilza() {
        var components = URLComponents()
        components.scheme = "filza"
        components.host = "view"
        components.path = "/var/mobile"
        guard let url = components.url else {
            browser.statusMessage = "Не удалось открыть Filza."
            return
        }
        UIApplication.shared.open(url, options: [:]) { opened in
            if !opened {
                browser.statusMessage = "В этой сборке Filza нет ссылки для открытия из приложения. Открой Filza отдельно."
            }
        }
    }
}

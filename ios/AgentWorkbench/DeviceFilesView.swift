import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct DeviceFilesView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var browser = DeviceFileBrowser()
    @State private var pathInput = "/var/mobile"
    @State private var isImporterPresented = false

    var body: some View {
        VStack(spacing: 0) {
                pathControl
                safetyNote
                if let statusMessage = browser.statusMessage {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .padding(.top, 8)
                }
                if let errorMessage = browser.errorMessage {
                    errorPanel(errorMessage)
                } else {
                    fileList
                }
            }
            .navigationTitle("На устройстве")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Button(action: goUp) {
                        Image(systemName: "arrow.up")
                    }
                    .accessibilityLabel("На уровень выше")
                    Button(action: openInFilza) {
                        Image(systemName: "arrow.up.right.square")
                    }
                    .accessibilityLabel("Открыть путь в Filza")
                }
            }
            .onAppear { browser.browse(pathInput) }
            .fileImporter(isPresented: $isImporterPresented, allowedContentTypes: [.data]) { result in
                switch result {
                case .success(let url): browser.importDocument(url)
                case .failure(let error): browser.errorMessage = error.localizedDescription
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
                                appState.deviceAttachment = AgentFileAttachment(path: preview.path, content: preview.content)
                                browser.preview = nil
                                browser.statusMessage = "Файл прикреплён. Он не отправится агентам, пока ты отдельно не запустишь задачу и не подтвердишь передачу."
                            }
                        }
                    }
                }
                .navigationViewStyle(.stack)
        }
    }

    private var pathControl: some View {
        HStack(spacing: 8) {
            TextField("Абсолютный путь", text: $pathInput)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.URL)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .onSubmit(openTypedPath)
            Button("Открыть", action: openTypedPath)
                .buttonStyle(.bordered)
        }
        .padding(.horizontal)
        .padding(.top, 10)
    }

    private var safetyNote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "hand.raised")
                .foregroundColor(.indigo)
            Text("Только просмотр. Ничего не сканируется автоматически. Для обычной сборки выбери файл через «Файлы»; расширенная сборка использует TrollStore entitlement.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }

    private var fileList: some View {
        List {
            Section(header: Text(browser.currentPath).textSelection(.enabled)) {
                ForEach(browser.entries) { entry in
                    Button {
                        if entry.isDirectory {
                            browser.browse(entry.path)
                            pathInput = entry.path
                        } else {
                            browser.open(entry)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: entry.isDirectory ? "folder" : "doc.text")
                                .foregroundColor(entry.isDirectory ? .indigo : .secondary)
                                .frame(width: 22)
                            Text(entry.name)
                                .lineLimit(1)
                            Spacer(minLength: 8)
                            Text(entry.sizeLabel)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func errorPanel(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "lock.doc")
                .font(.largeTitle)
                .foregroundColor(.secondary)
            Text(message)
                .font(.subheadline)
            Button("Выбрать файл через «Файлы»") { isImporterPresented = true }
                .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }

    private func goUp() {
        browser.goUp()
        pathInput = browser.currentPath
    }

    private func openTypedPath() {
        browser.browse(pathInput)
    }

    private func openInFilza() {
        var components = URLComponents()
        components.scheme = "filza"
        components.host = "view"
        components.path = browser.currentPath
        guard let url = components.url else {
            browser.statusMessage = "Не удалось сформировать ссылку для Filza."
            return
        }
        UIApplication.shared.open(url, options: [:]) { opened in
            if !opened {
                browser.statusMessage = "Filza не открыл ссылку. Проверь, что установлена версия Filza с URL scheme."
            }
        }
    }
}

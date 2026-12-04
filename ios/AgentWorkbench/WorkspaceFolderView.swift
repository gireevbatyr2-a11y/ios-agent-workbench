import SwiftUI
import UIKit

struct WorkspaceFolderView: View {
    @ObservedObject var access: WorkspaceFolderAccess
    @EnvironmentObject private var appState: AppState
    let relativePath: String

    @State private var entries: [WorkspaceFileEntry] = []
    @State private var preview: AgentFileAttachment?
    @State private var errorMessage: String?

    private var title: String {
        relativePath.isEmpty ? (access.folderName ?? "Рабочая папка") : URL(fileURLWithPath: relativePath).lastPathComponent
    }

    var body: some View {
        List {
            if let errorMessage {
                Text(errorMessage)
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
            if entries.isEmpty && errorMessage == nil {
                Text("В этой папке пока нет файлов.")
                    .foregroundColor(.secondary)
            }
            ForEach(entries) { entry in
                if entry.isDirectory {
                    NavigationLink(destination: WorkspaceFolderView(access: access, relativePath: entry.relativePath)) {
                        fileRow(entry)
                    }
                } else {
                    Button { open(entry) } label: {
                        fileRow(entry)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: attachCurrentFolder) {
                    Image(systemName: "paperclip")
                }
                .accessibilityLabel("Добавить папку в задачу")
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        openInFilza()
                    } label: {
                        Label("Открыть в Filza", systemImage: "arrow.up.right.square")
                    }
                    Button {
                        loadEntries()
                    } label: {
                        Label("Обновить список", systemImage: "arrow.clockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
            }
        }
        .onAppear(perform: loadEntries)
        .sheet(item: $preview) { attachment in
            NavigationView {
                ScrollView {
                    Text(attachment.content)
                        .font(.system(.body, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                }
                .navigationTitle(attachment.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Закрыть") { preview = nil }
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("К задаче") {
                            appState.deviceAttachment = attachment
                            preview = nil
                        }
                    }
                }
            }
            .navigationViewStyle(.stack)
        }
        .alert("Не удалось открыть файл", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("ОК", role: .cancel) { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private func openInFilza() {
        do {
            let url = try access.filzaURL(relativePath: relativePath)
            UIApplication.shared.open(url, options: [:]) { opened in
                if !opened {
                    errorMessage = "Эта сборка Filza не открывает пути из других приложений. Открой Filza отдельно."
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func fileRow(_ entry: WorkspaceFileEntry) -> some View {
        HStack(spacing: 12) {
            Image(systemName: entry.isDirectory ? "folder" : "doc.text")
                .foregroundColor(entry.isDirectory ? .indigo : .secondary)
                .frame(width: 22)
            Text(entry.name)
                .foregroundColor(.primary)
                .lineLimit(1)
            Spacer()
            if !entry.isDirectory {
                Text(ByteCountFormatter.string(fromByteCount: entry.size, countStyle: .file))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .contentShape(Rectangle())
    }

    private func loadEntries() {
        do {
            entries = try access.list(relativePath: relativePath)
            errorMessage = nil
        } catch {
            entries = []
            errorMessage = error.localizedDescription
        }
    }

    private func attachCurrentFolder() {
        do {
            preview = try access.readFolderText(relativePath: relativePath)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func open(_ entry: WorkspaceFileEntry) {
        do {
            preview = try access.readText(relativePath: entry.relativePath)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

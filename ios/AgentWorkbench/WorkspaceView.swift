import SwiftUI
import UniformTypeIdentifiers

struct WorkspaceView: View {
    @StateObject private var workspaceAccess = WorkspaceFolderAccess()
    @State private var projectName = ""
    @State private var isCreateAlertPresented = false
    @State private var isFolderPickerPresented = false
    @State private var message: String?

    var body: some View {
        NavigationView {
            List {
                Section {
                    if let folderName = workspaceAccess.folderName {
                        Label(folderName, systemImage: "folder.badge.gearshape")
                            .font(.body.weight(.medium))
                        Button("Сменить папку") { isFolderPickerPresented = true }
                        Button("Отвязать папку", role: .destructive) { workspaceAccess.clearFolder() }
                    } else {
                        Button {
                            isFolderPickerPresented = true
                        } label: {
                            Label("Выбрать папку в «Файлах»", systemImage: "folder.badge.plus")
                        }
                    }
                    if let error = workspaceAccess.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("Рабочая папка")
                } footer: {
                    Text("Выбери папку, затем нажми «Открыть». После выбора открой её содержимое ниже. Агенты увидят только добавленные тобой файлы.")
                }

                Section("Проекты") {
                    if workspaceAccess.folderName != nil {
                        NavigationLink(destination: WorkspaceFolderView(access: workspaceAccess, relativePath: "")) {
                            Label("Открыть файлы и папки", systemImage: "folder")
                        }
                    }
                    if workspaceAccess.folderName == nil {
                        EmptyStateView(
                            symbol: "folder.badge.plus",
                            title: "Сначала выбери папку",
                            detail: "Проекты будут создаваться внутри неё, а не в системных папках iPhone."
                        )
                        .padding(.vertical, 20)
                    } else if workspaceAccess.projectFolders.isEmpty {
                        EmptyStateView(
                            symbol: "folder",
                            title: "Проектов пока нет",
                            detail: "Нажми +, чтобы создать первую папку проекта."
                        )
                        .padding(.vertical, 20)
                    } else {
                        ForEach(workspaceAccess.projectFolders) { project in
                            NavigationLink(
                                destination: WorkspaceFolderView(access: workspaceAccess, relativePath: project.relativePath)
                            ) {
                                HStack(spacing: 12) {
                                    Image(systemName: "folder")
                                        .foregroundColor(.indigo)
                                    Text(project.name)
                                    Spacer()
                                    Text("Открыть")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Проекты")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { isCreateAlertPresented = true } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Создать папку проекта")
                    .disabled(workspaceAccess.folderName == nil)
                }
            }
            .fileImporter(
                isPresented: $isFolderPickerPresented,
                allowedContentTypes: [.folder],
                allowsMultipleSelection: false,
                onCompletion: selectFolder
            )
            .alert("Новый проект", isPresented: $isCreateAlertPresented) {
                TextField("Название проекта", text: $projectName)
                Button("Создать", action: createProject)
                Button("Отмена", role: .cancel) { projectName = "" }
            } message: {
                Text("Создастся папка внутри выбранной рабочей папки.")
            }
            .alert("Проекты", isPresented: Binding(
                get: { message != nil },
                set: { if !$0 { message = nil } }
            )) {
                Button("ОК", role: .cancel) { message = nil }
            } message: {
                Text(message ?? "")
            }
        }
        .navigationViewStyle(.stack)
        .onAppear(perform: refreshProjects)
    }

    private func selectFolder(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let folder = urls.first else {
                workspaceAccess.errorMessage = "Папка не выбрана. В «Файлах» выбери папку и нажми «Открыть»."
                return
            }
            do {
                try workspaceAccess.selectFolder(folder)
            } catch {
                workspaceAccess.errorMessage = error.localizedDescription
            }
        case .failure(let error):
            workspaceAccess.errorMessage = error.localizedDescription
        }
    }

    private func createProject() {
        do {
            try workspaceAccess.createProjectFolder(projectName)
            projectName = ""
        } catch {
            message = error.localizedDescription
        }
    }

    private func refreshProjects() {
        guard workspaceAccess.folderName != nil else { return }
        do {
            try workspaceAccess.reloadProjects()
        } catch {
            workspaceAccess.errorMessage = error.localizedDescription
        }
    }
}

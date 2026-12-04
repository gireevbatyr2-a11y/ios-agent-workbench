import SwiftUI
import UniformTypeIdentifiers

private enum WorkspacePickerKind {
    case folder
    case file
}

private enum WorkspaceSheet: Identifiable {
    case picker(WorkspacePickerKind)
    case preview(AgentFileAttachment)

    var id: String {
        switch self {
        case .picker(.folder): return "picker-folder"
        case .picker(.file): return "picker-file"
        case .preview(let attachment): return "preview-\(attachment.id)"
        }
    }
}

struct WorkspaceView: View {
    @StateObject private var workspaceAccess = WorkspaceFolderAccess()
    @State private var projectName = ""
    @State private var isCreateAlertPresented = false
    @State private var activeSheet: WorkspaceSheet?
    @State private var pendingFilePreview: AgentFileAttachment?
    @State private var message: String?

    private func pickerContentTypes(for kind: WorkspacePickerKind) -> [UTType] {
        switch kind {
        case .folder: return [.folder]
        case .file: return [.item]
        }
    }

    var body: some View {
        NavigationView {
            List {
                Section {
                    if let folderName = workspaceAccess.folderName {
                        Label(folderName, systemImage: "folder.badge.gearshape")
                            .font(.body.weight(.medium))
                        Button("Сменить папку") { presentPicker(.folder) }
                        Button("Отвязать папку", role: .destructive) { workspaceAccess.clearFolder() }
                    } else {
                        Button {
                            presentPicker(.folder)
                        } label: {
                            Label("Выбрать рабочую папку в «Файлах»", systemImage: "folder.badge.plus")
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
                    Text("Выбери папку и нажми «Открыть» в окне «Файлы». Приложение увидит только выбранную папку.")
                }

                Section {
                    Button {
                        presentPicker(.file)
                    } label: {
                        Label("Открыть файл из «Файлов»", systemImage: "doc.text")
                    }
                } header: {
                    Text("Отдельный файл")
                } footer: {
                    Text("Можно открыть текстовые файлы или PDF. Перед отправкой содержимое будет показано тебе.")
                }

                Section("Проекты и файлы") {
                    if workspaceAccess.folderName != nil {
                        NavigationLink(destination: WorkspaceFolderView(access: workspaceAccess, relativePath: "")) {
                            Label("Открыть выбранную папку", systemImage: "folder")
                        }
                    }
                    if workspaceAccess.folderName == nil {
                        EmptyStateView(
                            symbol: "folder.badge.plus",
                            title: "Сначала выбери папку",
                            detail: "Проекты появятся здесь после выбора рабочей папки."
                        )
                        .padding(.vertical, 20)
                    } else if workspaceAccess.projectFolders.isEmpty {
                        EmptyStateView(
                            symbol: "folder",
                            title: "Папок проектов пока нет",
                            detail: "Нажми +, чтобы создать первую папку внутри выбранного workspace."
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
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .picker(let kind):
                    DocumentPicker(
                        contentTypes: pickerContentTypes(for: kind),
                        allowsMultipleSelection: false,
                        onPick: { handlePickerResult($0, kind: kind) },
                        onDismiss: {
                            if let attachment = pendingFilePreview {
                                pendingFilePreview = nil
                                activeSheet = .preview(attachment)
                            } else {
                                activeSheet = nil
                            }
                        }
                    )
                case .preview(let attachment):
                    AgentAttachmentPreview(attachment: attachment)
                }
            }
            .alert("Новый проект", isPresented: $isCreateAlertPresented) {
                TextField("Название проекта", text: $projectName)
                Button("Создать", action: createProject)
                Button("Отмена", role: .cancel) { projectName = "" }
            } message: {
                Text("Создастся папка внутри выбранной рабочей папки.")
            }
            .alert("Не удалось открыть", isPresented: Binding(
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

    private func presentPicker(_ kind: WorkspacePickerKind) {
        activeSheet = .picker(kind)
    }

    private func handlePickerResult(_ result: Result<[URL], Error>, kind: WorkspacePickerKind) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            switch kind {
            case .folder:
                do {
                    try workspaceAccess.selectFolder(url)
                } catch {
                    workspaceAccess.errorMessage = error.localizedDescription
                }
            case .file:
                do {
                    pendingFilePreview = try AgentFileReader.read(from: url)
                } catch {
                    message = error.localizedDescription
                }
            }
        case .failure(let error):
            message = error.localizedDescription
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

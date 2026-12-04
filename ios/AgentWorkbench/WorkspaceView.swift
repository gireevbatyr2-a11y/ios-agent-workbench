import SwiftUI

struct WorkspaceView: View {
    @AppStorage("projectNames") private var storedProjects = "[]"
    @State private var projectName = ""
    @State private var isCreateAlertPresented = false
    @State private var message: String?

    private var projects: [String] {
        (try? JSONDecoder().decode([String].self, from: Data(storedProjects.utf8))) ?? []
    }

    var body: some View {
        NavigationView {
            List {
                Section("Устройство") {
                    NavigationLink(destination: DeviceFilesView()) {
                        Label("Файлы устройства", systemImage: "iphone")
                    }
                }
                Section("Проекты") {
                    if projects.isEmpty {
                        EmptyStateView(
                            symbol: "folder.badge.plus",
                            title: "Проектов пока нет",
                            detail: "Создай рабочую папку для файлов и будущих задач агентов."
                        )
                        .padding(.vertical, 20)
                    } else {
                        ForEach(projects, id: \.self) { project in
                            Label(project, systemImage: "folder")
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
                    .accessibilityLabel("Создать проект")
                }
            }
            .alert("Новый проект", isPresented: $isCreateAlertPresented) {
                TextField("Название", text: $projectName)
                Button("Создать", action: createProject)
                Button("Отмена", role: .cancel) { projectName = "" }
            } message: {
                Text("Название можно изменить позже.")
            }
            .alert("Проект", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
                Button("ОК", role: .cancel) { message = nil }
            } message: {
                Text(message ?? "")
            }
        }
        .navigationViewStyle(.stack)
    }

    private func createProject() {
        let name = projectName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        guard !projects.contains(where: { $0.localizedCaseInsensitiveCompare(name) == .orderedSame }) else {
            message = "Проект с таким названием уже существует."
            return
        }
        var updated = projects
        updated.append(name)
        if let data = try? JSONEncoder().encode(updated), let string = String(data: data, encoding: .utf8) {
            storedProjects = string
        }
        projectName = ""
    }
}

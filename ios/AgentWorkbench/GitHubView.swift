import SwiftUI

struct GitHubView: View {
    private let repository = URL(string: "https://github.com/gireevbatyr2-a11y/ios-agent-workbench")!
    private let actions = URL(string: "https://github.com/gireevbatyr2-a11y/ios-agent-workbench/actions")!

    var body: some View {
        List {
            Section("Проект") {
                Link(destination: repository) {
                    Label("Открыть репозиторий", systemImage: "chevron.left.forwardslash.chevron.right")
                }
                Link(destination: actions) {
                    Label("Сборки и IPA", systemImage: "arrow.down.circle")
                }
            }
            Section("Текущая версия") {
                Label("Стандартная сборка работает в режиме песочницы iOS.", systemImage: "checkmark.circle")
                Label("Расширенная сборка временно отключена: проверяем причину сбоя.", systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundColor(.secondary)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Сборки")
        .navigationBarTitleDisplayMode(.inline)
    }
}

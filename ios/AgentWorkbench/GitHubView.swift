import SwiftUI

struct GitHubView: View {
    private let repository = URL(string: "https://github.com/gireevbatyr2-a11y/ios-agent-workbench")!
    private let actions = URL(string: "https://github.com/gireevbatyr2-a11y/ios-agent-workbench/actions")!

    var body: some View {
        NavigationView {
            List {
                Section("Репозиторий") {
                    Link(destination: repository) {
                        Label("ios-agent-workbench", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                    Link(destination: actions) {
                        Label("GitHub Actions и артефакты сборки", systemImage: "play.rectangle")
                    }
                }
                Section("Сборка") {
                    Label("При push в main GitHub Actions собирает Simulator .app и IPA для TrollStore.", systemImage: "checkmark.circle")
                    Label("IPA не подписан для App Store; установка рассчитана на совместимый TrollStore.", systemImage: "lock")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                Section("Встроенная интеграция") {
                    Text("Управление репозиториями и запуск Actions прямо из приложения — отдельный модуль. Он будет использовать ограниченный GitHub-токен из Keychain, а не секрет, вшитый в приложение.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("GitHub и сборка")
        }
    }
}

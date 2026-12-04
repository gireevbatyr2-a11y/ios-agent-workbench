import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            ChatView()
                .tabItem { Label("Чат", systemImage: "bubble.left.and.bubble.right") }
            AgentsView()
                .tabItem { Label("Агенты", systemImage: "person.3") }
            WorkspaceView()
                .tabItem { Label("Проекты", systemImage: "folder") }
            ModelsView()
                .tabItem { Label("Модели", systemImage: "cpu") }
            GitHubView()
                .tabItem { Label("Сборка", systemImage: "hammer") }
        }
    }
}

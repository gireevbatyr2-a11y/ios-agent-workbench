import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            ChatView()
                .tabItem { Label("Чат", systemImage: "bubble.left.and.bubble.right") }
            AgentsView()
                .tabItem { Label("Агенты", systemImage: "person.2") }
            WorkspaceView()
                .tabItem { Label("Проекты", systemImage: "folder") }
            SettingsView()
                .tabItem { Label("Настройки", systemImage: "gearshape") }
        }
    }
}

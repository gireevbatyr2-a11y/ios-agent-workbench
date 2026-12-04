import SwiftUI

@main
struct AgentWorkbenchApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(appState)
                .tint(.indigo)
        }
    }
}

import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var mode: InferenceMode {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: "inferenceMode") }
    }
    @Published var localModels = LocalModelLibrary()

    init() {
        let saved = UserDefaults.standard.string(forKey: "inferenceMode")
        mode = InferenceMode(rawValue: saved ?? "") ?? .providers
    }
}

enum InferenceMode: String, CaseIterable, Identifiable {
    case onDevice
    case providers

    var id: String { rawValue }
    var title: String { self == .onDevice ? "Локальная" : "Провайдеры" }
}

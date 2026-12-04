import Foundation

struct ProviderDefinition: Identifiable {
    enum ProtocolType { case openAICompatible, gemini }

    let id: String
    let name: String
    let description: String
    let freeAccessNote: String
    let model: String
    let endpoint: URL
    let protocolType: ProtocolType
    let keyPage: URL

    static let all: [ProviderDefinition] = [
        ProviderDefinition(
            id: "openrouter",
            name: "OpenRouter",
            description: "Маршрутизатор моделей с бесплатным пулом.",
            freeAccessNote: "Пул и лимиты меняются; используется маршрут openrouter/free.",
            model: "openrouter/free",
            endpoint: URL(string: "https://openrouter.ai/api/v1/chat/completions")!,
            protocolType: .openAICompatible,
            keyPage: URL(string: "https://openrouter.ai/settings/keys")!
        ),
        ProviderDefinition(
            id: "gemini",
            name: "Google Gemini",
            description: "Прямой доступ к Gemini Developer API.",
            freeAccessNote: "Бесплатные лимиты зависят от модели, проекта и тарифа аккаунта.",
            model: "gemini-3.8-flash",
            endpoint: URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:generateContent")!,
            protocolType: .gemini,
            keyPage: URL(string: "https://aistudio.google.com/app/apikey")!
        ),
        ProviderDefinition(
            id: "groq",
            name: "Groq",
            description: "Быстрый API с бесплатным планом.",
            freeAccessNote: "Модель и квоты могут меняться; исходное значение — gpt-oss-120b.",
            model: "openai/gpt-oss-120b",
            endpoint: URL(string: "https://api.groq.com/openai/v1/chat/completions")!,
            protocolType: .openAICompatible,
            keyPage: URL(string: "https://console.groq.com/keys")!
        )
    ]
}

struct ConversationTurn: Codable {
    let role: String
    let text: String

    enum CodingKeys: String, CodingKey {
        case role
        case text = "content"
    }
}

import Foundation

struct ProviderDefinition: Identifiable {
    enum ProtocolType { case openAICompatible, gemini, cloudflare }

    let id: String
    let name: String
    let description: String
    let freeAccessNote: String
    let model: String
    let endpoint: URL
    let protocolType: ProtocolType
    let keyPage: URL
    let requiresAccountID: Bool
    let requiresFreeAccountConfirmation: Bool

    var accountIDKey: String { "\(id).accountID" }
    var freeAccountConfirmationKey: String { "provider.free.confirmed.\(id)" }

    func hasCredentials(using vault: KeychainVault) -> Bool {
        vault.hasKey(for: id) && (!requiresAccountID || vault.hasKey(for: accountIDKey))
    }

    func isConnected(using vault: KeychainVault) -> Bool {
        guard hasCredentials(using: vault) else { return false }
        return !requiresFreeAccountConfirmation || UserDefaults.standard.bool(forKey: freeAccountConfirmationKey)
    }

    static let all: [ProviderDefinition] = [
        ProviderDefinition(
            id: "openrouter",
            name: "OpenRouter",
            description: "Один ключ для меняющегося пула бесплатных моделей.",
            freeAccessNote: "Маршрут openrouter/free выбирает бесплатную модель. Для нового аккаунта есть дневной лимит запросов.",
            model: "openrouter/free",
            endpoint: URL(string: "https://openrouter.ai/api/v1/chat/completions")!,
            protocolType: .openAICompatible,
            keyPage: URL(string: "https://openrouter.ai/settings/keys")!,
            requiresAccountID: false,
            requiresFreeAccountConfirmation: false
        ),
        ProviderDefinition(
            id: "gemini",
            name: "Google Gemini",
            description: "Прямой доступ к Gemini Developer API.",
            freeAccessNote: "Бесплатная квота зависит от модели и аккаунта; отключи платный биллинг, если нужен жёсткий предел $0.",
            model: "gemini-3.8-flash",
            endpoint: URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:generateContent")!,
            protocolType: .gemini,
            keyPage: URL(string: "https://aistudio.google.com/app/apikey")!,
            requiresAccountID: false,
            requiresFreeAccountConfirmation: true
        ),
        ProviderDefinition(
            id: "groq",
            name: "Groq",
            description: "Быстрые бесплатные запросы с ограничением скорости.",
            freeAccessNote: "Квоты и доступные модели зависят от бесплатного тарифа Groq.",
            model: "openai/gpt-oss-120b",
            endpoint: URL(string: "https://api.groq.com/openai/v1/chat/completions")!,
            protocolType: .openAICompatible,
            keyPage: URL(string: "https://console.groq.com/keys")!,
            requiresAccountID: false,
            requiresFreeAccountConfirmation: true
        ),
        ProviderDefinition(
            id: "nvidia",
            name: "NVIDIA NIM",
            description: "Бесплатный тестовый API с лимитом запросов.",
            freeAccessNote: "У тестовых моделей NVIDIA обычно лимит до 40 запросов в минуту; после лимита запросы отклоняются, без оплаты за токены.",
            model: "nvidia/nemotron-3-ultra-550b-a55b",
            endpoint: URL(string: "https://integrate.api.nvidia.com/v1/chat/completions")!,
            protocolType: .openAICompatible,
            keyPage: URL(string: "https://build.nvidia.com/nvidia/nemotron-3-ultra-550b-a55b")!,
            requiresAccountID: false,
            requiresFreeAccountConfirmation: true
        ),
        ProviderDefinition(
            id: "cloudflare",
            name: "Cloudflare Workers AI",
            description: "Бесплатная дневная квота; нужны ключ и Account ID.",
            freeAccessNote: "На бесплатном плане выделяется 10 000 Neurons в день. На платном плане превышение квоты оплачивается.",
            model: "@cf/zai-org/glm-4.7-flash",
            endpoint: URL(string: "https://api.cloudflare.com/client/v4/accounts")!,
            protocolType: .cloudflare,
            keyPage: URL(string: "https://dash.cloudflare.com/profile/api-tokens")!,
            requiresAccountID: true,
            requiresFreeAccountConfirmation: true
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

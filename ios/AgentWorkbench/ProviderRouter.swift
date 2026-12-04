import Foundation

struct ProviderReply {
    let providerName: String
    let text: String
}

struct ProviderRouter {
    private let vault = KeychainVault()

    func reply(to conversation: [ConversationTurn]) async throws -> ProviderReply {
        var failures: [String] = []
        var foundKey = false

        for provider in ProviderDefinition.all {
            guard provider.isConnected(using: vault) else { continue }
            guard let key = try vault.read(for: provider.id), !key.isEmpty else { continue }
            foundKey = true

            if let cooldown = UserDefaults.standard.object(forKey: cooldownKey(for: provider)) as? Date, cooldown > Date() {
                failures.append("\(provider.name): временно пропущен после исчерпания лимита")
                continue
            }
            UserDefaults.standard.removeObject(forKey: cooldownKey(for: provider))

            do {
                let text: String
                switch provider.protocolType {
                case .openAICompatible:
                    text = try await openAICompatibleReply(conversation, key: key, provider: provider)
                case .gemini:
                    text = try await geminiReply(conversation, key: key, provider: provider)
                case .cloudflare:
                    text = try await cloudflareReply(conversation, key: key, provider: provider)
                }
                return ProviderReply(providerName: provider.name, text: text)
            } catch {
                guard shouldFallback(after: error) else { throw error }
                recordCooldown(for: provider, after: error)
                failures.append("\(provider.name): \(error.localizedDescription)")
            }
        }

        if !foundKey { throw ProviderRouterError.noConfiguredProvider }
        throw ProviderRouterError.allFailed(failures)
    }

    private func shouldFallback(after error: Error) -> Bool {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .timedOut, .cannotFindHost, .cannotConnectToHost, .networkConnectionLost, .notConnectedToInternet, .dnsLookupFailed:
                return true
            default:
                return false
            }
        }
        guard let providerError = error as? ProviderRouterError else { return false }
        guard case .http(_, let status, let message) = providerError else { return false }
        if [402, 408, 409, 423, 425, 429, 500, 502, 503, 504].contains(status) { return true }
        let normalized = message.lowercased()
        return ["quota", "rate limit", "resource_exhausted", "exhausted", "too many requests", "overloaded", "daily limit", "limit exceeded", "free allocation"].contains(where: normalized.contains)
    }

    private func cooldownKey(for provider: ProviderDefinition) -> String {
        "provider.cooldown.\(provider.id)"
    }

    private func recordCooldown(for provider: ProviderDefinition, after error: Error) {
        guard case ProviderRouterError.http(_, let status, let message) = error else { return }
        let normalized = message.lowercased()
        let duration: TimeInterval
        if normalized.contains("per day") || normalized.contains("daily") || normalized.contains("free allocation") {
            duration = 24 * 60 * 60
        } else if status == 429 {
            duration = 60
        } else if status == 402 || normalized.contains("quota") || normalized.contains("rate limit") {
            duration = 60 * 60
        } else {
            return
        }
        UserDefaults.standard.set(Date().addingTimeInterval(duration), forKey: cooldownKey(for: provider))
    }

    private func openAICompatibleReply(_ conversation: [ConversationTurn], key: String, provider: ProviderDefinition) async throws -> String {
        var request = URLRequest(url: provider.endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if provider.id == "openrouter" {
            request.setValue("https://github.com/gireevbatyr2-a11y/ios-agent-workbench", forHTTPHeaderField: "HTTP-Referer")
            request.setValue("Agent Workbench", forHTTPHeaderField: "X-Title")
        }
        request.httpBody = try JSONEncoder().encode(OpenAIChatRequest(model: provider.model, messages: conversation))
        let (data, response) = try await URLSession.shared.data(for: request)
        try ensureSuccess(data: data, response: response, provider: provider.name)
        let decoded = try JSONDecoder().decode(OpenAIChatResponse.self, from: data)
        guard let text = decoded.choices.first?.message.content, !text.isEmpty else {
            throw ProviderRouterError.emptyResponse(provider.name)
        }
        return text
    }

    private func geminiReply(_ conversation: [ConversationTurn], key: String, provider: ProviderDefinition) async throws -> String {
        var request = URLRequest(url: provider.endpoint)
        request.httpMethod = "POST"
        request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let systemText = conversation.filter { $0.role == "system" }.map(\.text).joined(separator: "\n\n")
        let contents = conversation.filter { $0.role != "system" }.map { turn in
            GeminiRequestContent(role: turn.role == "assistant" ? "model" : "user", parts: [GeminiRequestPart(text: turn.text)])
        }
        let systemInstruction = systemText.isEmpty ? nil : GeminiSystemInstruction(parts: [GeminiRequestPart(text: systemText)])
        request.httpBody = try JSONEncoder().encode(GeminiRequest(systemInstruction: systemInstruction, contents: contents))
        let (data, response) = try await URLSession.shared.data(for: request)
        try ensureSuccess(data: data, response: response, provider: provider.name)
        let decoded = try JSONDecoder().decode(GeminiResponse.self, from: data)
        let text = decoded.candidates?.first?.content?.parts?.compactMap(\.text).joined() ?? ""
        guard !text.isEmpty else { throw ProviderRouterError.emptyResponse(provider.name) }
        return text
    }

    private func cloudflareReply(_ conversation: [ConversationTurn], key: String, provider: ProviderDefinition) async throws -> String {
        guard let accountID = try vault.read(for: provider.accountIDKey),
              accountID.range(of: "^[A-Fa-f0-9]{32}$", options: .regularExpression) != nil else {
            throw ProviderRouterError.invalidConfiguration(provider.name)
        }
        var components = URLComponents(url: provider.endpoint, resolvingAgainstBaseURL: false)!
        components.path += "/\(accountID)/ai/run/\(provider.model)"
        guard let url = components.url else { throw ProviderRouterError.invalidResponse(provider.name) }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(CloudflareChatRequest(messages: conversation))
        let (data, response) = try await URLSession.shared.data(for: request)
        try ensureSuccess(data: data, response: response, provider: provider.name)
        let decoded = try JSONDecoder().decode(CloudflareChatResponse.self, from: data)
        guard let text = decoded.result?.response, !text.isEmpty else {
            throw ProviderRouterError.emptyResponse(provider.name)
        }
        return text
    }

    private func ensureSuccess(data: Data, response: URLResponse, provider: String) throws {
        guard let http = response as? HTTPURLResponse else {
            throw ProviderRouterError.invalidResponse(provider)
        }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data.prefix(320), encoding: .utf8) ?? "ошибка без текста"
            let message = (try? JSONDecoder().decode(APIErrorEnvelope.self, from: data))?.error?.message
                ?? (try? JSONDecoder().decode(APIErrorEnvelope.self, from: data))?.message
                ?? body
            throw ProviderRouterError.http(provider, http.statusCode, message)
        }
    }
}

private struct OpenAIChatRequest: Encodable {
    let model: String
    let messages: [ConversationTurn]
}

private struct OpenAIChatResponse: Decodable {
    let choices: [Choice]

    struct Choice: Decodable {
        let message: Message
    }

    struct Message: Decodable {
        let content: String?
    }
}

private struct GeminiRequest: Encodable {
    let systemInstruction: GeminiSystemInstruction?
    let contents: [GeminiRequestContent]
}

private struct GeminiSystemInstruction: Encodable {
    let parts: [GeminiRequestPart]
}

private struct GeminiRequestContent: Encodable {
    let role: String
    let parts: [GeminiRequestPart]
}

private struct GeminiRequestPart: Encodable {
    let text: String
}

private struct GeminiResponse: Decodable {
    let candidates: [Candidate]?

    struct Candidate: Decodable {
        let content: Content?
    }

    struct Content: Decodable {
        let parts: [Part]?
    }

    struct Part: Decodable {
        let text: String?
    }
}

private struct CloudflareChatRequest: Encodable {
    let messages: [ConversationTurn]
}

private struct CloudflareChatResponse: Decodable {
    let result: ResultPayload?

    struct ResultPayload: Decodable {
        let response: String?
    }
}

private struct APIErrorEnvelope: Decodable {
    let error: APIErrorDetail?
    let message: String?

    struct APIErrorDetail: Decodable {
        let message: String?
    }
}

enum ProviderRouterError: LocalizedError {
    case noConfiguredProvider
    case allFailed([String])
    case http(String, Int, String)
    case emptyResponse(String)
    case invalidResponse(String)
    case invalidConfiguration(String)

    var errorDescription: String? {
        switch self {
        case .noConfiguredProvider:
            return "Нет подключённых облачных сервисов. Добавь ключи в Настройках."
        case .http(let provider, let status, let body):
            return "\(provider): HTTP \(status) — \(body)"
        case .emptyResponse(let provider):
            return "\(provider) вернул пустой ответ."
        case .invalidResponse(let provider):
            return "\(provider) вернул ответ в неожиданном формате."
        case .invalidConfiguration(let provider):
            return "Проверь Account ID и ключ для \(provider)."
        case .allFailed(let failures):
            return "Не удалось получить ответ ни от одного подключённого провайдера. " + failures.joined(separator: " · ")
        }
    }
}

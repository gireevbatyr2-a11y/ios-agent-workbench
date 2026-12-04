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
            let key: String?
            key = try vault.read(for: provider.id)
            guard let key, !key.isEmpty else { continue }
            foundKey = true

            do {
                let text: String
                switch provider.protocolType {
                case .openAICompatible:
                    text = try await openAICompatibleReply(conversation, key: key, provider: provider)
                case .gemini:
                    text = try await geminiReply(conversation, key: key, provider: provider)
                }
                return ProviderReply(providerName: provider.name, text: text)
            } catch {
                guard shouldFallback(after: error) else { throw error }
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
        return ["quota", "rate limit", "resource_exhausted", "exhausted", "too many requests", "overloaded"].contains(where: normalized.contains)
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
        let contents = conversation.map { turn in
            GeminiRequestContent(role: turn.role == "assistant" ? "model" : "user", parts: [GeminiRequestPart(text: turn.text)])
        }
        request.httpBody = try JSONEncoder().encode(GeminiRequest(contents: contents))
        let (data, response) = try await URLSession.shared.data(for: request)
        try ensureSuccess(data: data, response: response, provider: provider.name)
        let decoded = try JSONDecoder().decode(GeminiResponse.self, from: data)
        let text = decoded.candidates?.first?.content?.parts?.compactMap(\.text).joined() ?? ""
        guard !text.isEmpty else { throw ProviderRouterError.emptyResponse(provider.name) }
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
    let contents: [GeminiRequestContent]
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

    var errorDescription: String? {
        switch self {
        case .noConfiguredProvider:
            return "Нет подключённых API-ключей. Добавь ключи во вкладке «Модели»."
        case .http(let provider, let status, let body):
            return "\(provider): HTTP \(status) — \(body)"
        case .emptyResponse(let provider):
            return "\(provider) вернул пустой ответ."
        case .invalidResponse(let provider):
            return "\(provider) вернул ответ в неожиданном формате."
        case .allFailed(let failures):
            return "Не удалось получить ответ ни от одного подключённого провайдера. " + failures.joined(separator: " · ")
        }
    }
}

import Foundation

struct AgentRole: Identifiable {
    let id: String
    let name: String
    let purpose: String
    let instruction: String

    static let pipeline = [
        AgentRole(
            id: "planner",
            name: "Координатор",
            purpose: "Разбивает запрос на проверяемые части.",
            instruction: "Составь план, критерии хорошего ответа и список неизвестного. Не решай задачу за остальных."
        ),
        AgentRole(
            id: "analyst",
            name: "Специалист",
            purpose: "Готовит основное решение по запросу.",
            instruction: "Реши задачу по имеющимся данным и плану. Отделяй известное от предположений."
        ),
        AgentRole(
            id: "reviewer",
            name: "Критик",
            purpose: "Ищет ошибки, пропуски и неподтверждённые выводы.",
            instruction: "Найди слабые места в предыдущей работе, проверь логику, укажи риски и то, что нельзя подтвердить."
        ),
        AgentRole(
            id: "synthesizer",
            name: "Редактор",
            purpose: "Собирает итог после проверки.",
            instruction: "Подготовь ясный итог, исправь замечания критика и явно обозначь оставшуюся неопределённость."
        )
    ]

    func prompt(task: String, previous: [AgentRunResult]) -> String {
        let priorWork = previous.map { "### \($0.roleName) (\($0.providerName))\n\($0.text)" }.joined(separator: "\n\n")
        return """
        Ты работаешь в команде ИИ-агентов. Твоя роль: \(name).
        Цель роли: \(purpose)
        Инструкция: \(instruction)

        Ограничения: у тебя есть только текст запроса и материалы ниже. Не утверждай, что проверял интернет, файлы или устройство; внешние инструменты в этом запуске не подключены. Не выдумывай источники, факты и результаты проверок. Если данных недостаточно, скажи это прямо.

        Запрос пользователя:
        \(task)

        Предыдущая работа команды:
        \(priorWork.isEmpty ? "Пока нет." : priorWork)
        """
    }
}

struct AgentRunResult: Identifiable {
    let id = UUID()
    let sequence: Int
    let roleName: String
    let providerName: String
    let text: String
}

@MainActor
struct AgentOrchestrator {
    private let router = ProviderRouter()

    func run(task: String, progress: (AgentRunResult) -> Void) async throws {
        var results: [AgentRunResult] = []
        for (index, role) in AgentRole.pipeline.enumerated() {
            try Task.checkCancellation()
            let prompt = role.prompt(task: task, previous: results)
            let reply = try await router.reply(to: [ConversationTurn(role: "user", text: prompt)])
            let result = AgentRunResult(
                sequence: index + 1,
                roleName: role.name,
                providerName: reply.providerName,
                text: reply.text
            )
            results.append(result)
            progress(result)
        }
    }
}

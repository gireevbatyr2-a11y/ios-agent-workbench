import SwiftUI

private struct AgentCard: Identifiable {
    let id: String
    let title: String
    let role: String
    let symbol: String

    static let planned = [
        AgentCard(id: "coordinator", title: "Координатор", role: "Делит запрос на этапы и собирает результат команды.", symbol: "point.3.connected.trianglepath.dotted"),
        AgentCard(id: "researcher", title: "Исследователь", role: "Ищет и сверяет материалы, фиксирует источники.", symbol: "magnifyingglass"),
        AgentCard(id: "builder", title: "Разработчик", role: "Предлагает и проверяет изменения в проекте.", symbol: "hammer"),
        AgentCard(id: "reviewer", title: "Ревьюер", role: "Проверяет выводы, код и факты на ошибки.", symbol: "checkmark.shield")
    ]
}

struct AgentsView: View {
    var body: some View {
        NavigationView {
            List {
                Section {
                    Text("Команда будет передавать подзадачи между агентами, сохранять промежуточные результаты и просить перепроверку. Пока здесь зафиксированы роли первого прототипа; запуск агентов добавляется отдельным этапом.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                Section("Роли") {
                    ForEach(AgentCard.planned) { agent in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: agent.symbol)
                                .font(.title3)
                                .foregroundColor(.indigo)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(agent.title).font(.headline)
                                Text(agent.role).font(.footnote).foregroundColor(.secondary)
                            }
                            Spacer()
                            Text("ПЛАН")
                                .font(.caption2.weight(.semibold))
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 5)
                    }
                }
            }
            .navigationTitle("Агенты")
        }
    }
}

import SwiftUI
import UIKit

@main
struct AccessProbeApp: App {
    var body: some Scene {
        WindowGroup {
            AccessProbeView()
        }
    }
}

struct AccessProbeView: View {
    @State private var result = "Проверка ещё не запускалась"

    var body: some View {
        NavigationView {
            VStack(spacing: 18) {
                Image(systemName: "lock.open.laptopcomputer")
                    .font(.system(size: 42))
                    .foregroundColor(.accentColor)
                Text("Проверка TrollStore-доступа")
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                Text("iOS \(UIDevice.current.systemVersion) · только локальная проверка")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text("Приложение не отправляет данные в сеть и ничего не изменяет.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                Button("Проверить /var/mobile") {
                    checkAccess()
                }
                .buttonStyle(.borderedProminent)
                Text(result)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .padding(24)
            .navigationTitle("Проверка доступа")
            .navigationBarTitleDisplayMode(.inline)
        }
        .navigationViewStyle(.stack)
    }

    private func checkAccess() {
        do {
            let entries = try FileManager.default.contentsOfDirectory(atPath: "/var/mobile")
            result = "Доступ подтверждён. Найдено элементов: \(entries.count)."
        } catch {
            result = "Доступ не получен: \(error.localizedDescription)"
        }
    }
}

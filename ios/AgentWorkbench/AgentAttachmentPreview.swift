import SwiftUI

struct AgentAttachmentPreview: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    let attachment: AgentFileAttachment

    var body: some View {
        NavigationView {
            ScrollView {
                Text(attachment.content)
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .navigationTitle(attachment.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Закрыть") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("К задаче") {
                        appState.deviceAttachment = attachment
                        dismiss()
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

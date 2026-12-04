import Combine
import Foundation

struct DeviceFilePreview: Identifiable {
    let name: String
    let content: String

    var id: String { name }
}

@MainActor
final class DeviceFileBrowser: ObservableObject {
    @Published var preview: DeviceFilePreview?
    @Published var statusMessage: String?
    @Published var errorMessage: String?

    private let maximumPreviewBytes = 256 * 1024

    func importDocument(_ url: URL) {
        errorMessage = nil
        statusMessage = nil
        let hasSecurityScope = url.startAccessingSecurityScopedResource()
        defer {
            if hasSecurityScope {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let values = try url.resourceValues(forKeys: [.fileSizeKey, .nameKey])
            if let size = values.fileSize, size > maximumPreviewBytes {
                throw DeviceFileBrowserError.tooLarge
            }
            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            guard data.count <= maximumPreviewBytes else {
                throw DeviceFileBrowserError.tooLarge
            }
            guard let text = String(data: data, encoding: .utf8) else {
                throw DeviceFileBrowserError.notText
            }
            preview = DeviceFilePreview(name: values.name ?? url.lastPathComponent, content: text)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

enum DeviceFileBrowserError: LocalizedError {
    case tooLarge
    case notText

    var errorDescription: String? {
        switch self {
        case .tooLarge:
            return "Для безопасного предпросмотра предел — 256 КБ."
        case .notText:
            return "Можно прикрепить только текстовый файл."
        }
    }
}

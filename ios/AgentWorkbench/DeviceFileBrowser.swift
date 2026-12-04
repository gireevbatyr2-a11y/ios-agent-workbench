import Foundation
import Combine

struct DeviceFileEntry: Identifiable {
    let path: String
    let name: String
    let isDirectory: Bool
    let size: Int64

    var id: String { path }
    var sizeLabel: String { isDirectory ? "Папка" : ByteCountFormatter.string(fromByteCount: size, countStyle: .file) }
}

struct DeviceFilePreview: Identifiable {
    let path: String
    let content: String

    var id: String { path }
    var name: String { URL(fileURLWithPath: path).lastPathComponent }
}

@MainActor
final class DeviceFileBrowser: ObservableObject {
    @Published private(set) var currentPath = "/var/mobile"
    @Published private(set) var entries: [DeviceFileEntry] = []
    @Published var preview: DeviceFilePreview?
    @Published var errorMessage: String?
    @Published var statusMessage: String?

    private let maximumPreviewBytes: Int64 = 262_144

    func browse(_ rawPath: String) {
        guard rawPath.hasPrefix("/") else {
            errorMessage = "Укажи абсолютный путь, начинающийся с / ."
            entries = []
            return
        }
        let url = URL(fileURLWithPath: rawPath).standardizedFileURL
        do {
            let urls = try FileManager.default.contentsOfDirectory(
                at: url,
                includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
                options: []
            )
            let items = try urls.map { child -> DeviceFileEntry in
                let values = try child.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
                return DeviceFileEntry(
                    path: child.path,
                    name: child.lastPathComponent,
                    isDirectory: values.isDirectory ?? false,
                    size: Int64(values.fileSize ?? 0)
                )
            }
            entries = items.sorted {
                if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
                return $0.name.localizedStandardCompare($1.name) == .orderedAscending
            }
            currentPath = url.path
            errorMessage = nil
            statusMessage = nil
        } catch {
            entries = []
            errorMessage = "Не удалось открыть \(url.path): \(error.localizedDescription)"
        }
    }

    func goUp() {
        let parent = URL(fileURLWithPath: currentPath).deletingLastPathComponent().path
        browse(parent == currentPath ? "/" : parent)
    }

    func open(_ entry: DeviceFileEntry) {
        if entry.isDirectory {
            browse(entry.path)
            return
        }
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: entry.path)
            guard attributes[.type] as? FileAttributeType == .typeRegular else {
                throw DeviceFileBrowserError.notRegularFile
            }
            let size = (attributes[.size] as? NSNumber)?.int64Value ?? 0
            guard size <= maximumPreviewBytes else { throw DeviceFileBrowserError.tooLarge }
            let data = try Data(contentsOf: URL(fileURLWithPath: entry.path), options: [.mappedIfSafe])
            guard let text = String(data: data, encoding: .utf8) else { throw DeviceFileBrowserError.notText }
            preview = DeviceFilePreview(path: entry.path, content: text)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func importDocument(_ source: URL) {
        let hasAccess = source.startAccessingSecurityScopedResource()
        defer { if hasAccess { source.stopAccessingSecurityScopedResource() } }
        do {
            let attributes = try FileManager.default.attributesOfItem(atPath: source.path)
            let size = (attributes[.size] as? NSNumber)?.int64Value ?? 0
            guard size <= maximumPreviewBytes else { throw DeviceFileBrowserError.tooLarge }
            let data = try Data(contentsOf: source)
            guard let text = String(data: data, encoding: .utf8) else { throw DeviceFileBrowserError.notText }
            preview = DeviceFilePreview(path: source.path, content: text)
            errorMessage = nil
            statusMessage = "Файл открыт через системный выбор файлов."
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

enum DeviceFileBrowserError: LocalizedError {
    case tooLarge
    case notText
    case notRegularFile

    var errorDescription: String? {
        switch self {
        case .tooLarge: return "Для безопасного предпросмотра ограничение — 256 КБ."
        case .notText: return "Этот файл нельзя безопасно показать как текст."
        case .notRegularFile: return "Открывать можно только обычные файлы."
        }
    }
}

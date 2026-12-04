import Foundation
import Combine

struct LocalModel: Identifiable {
    let id: String
    let name: String
    let url: URL
    let size: Int64

    var sizeLabel: String {
        ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

@MainActor
final class LocalModelLibrary: ObservableObject {
    @Published private(set) var models: [LocalModel] = []
    @Published var statusMessage: String?

    init() {
        reload()
    }

    func reload() {
        do {
            let directory = try modelsDirectory()
            let urls = try FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [.fileSizeKey],
                options: [.skipsHiddenFiles]
            )
            models = urls
                .filter { $0.pathExtension.lowercased() == "gguf" }
                .map { url in
                    let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                    return LocalModel(id: url.lastPathComponent, name: url.deletingPathExtension().lastPathComponent, url: url, size: Int64(size))
                }
                .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        } catch {
            models = []
            statusMessage = error.localizedDescription
        }
    }

    func importModel(from source: URL) throws {
        guard source.pathExtension.lowercased() == "gguf" else { throw LocalModelLibraryError.unsupportedFormat }
        let hasAccess = source.startAccessingSecurityScopedResource()
        defer { if hasAccess { source.stopAccessingSecurityScopedResource() } }
        let directory = try modelsDirectory()
        let destination = directory.appendingPathComponent(source.lastPathComponent)
        let finalURL = FileManager.default.fileExists(atPath: destination.path)
            ? directory.appendingPathComponent("\(UUID().uuidString.prefix(8))-\(source.lastPathComponent)")
            : destination
        try FileManager.default.copyItem(at: source, to: finalURL)
        statusMessage = "Модель \(source.lastPathComponent) добавлена в библиотеку."
        reload()
    }

    private func modelsDirectory() throws -> URL {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = support.appendingPathComponent("Models", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
        return directory
    }
}

enum LocalModelLibraryError: LocalizedError {
    case unsupportedFormat

    var errorDescription: String? {
        "Пока поддерживаются только файлы GGUF."
    }
}

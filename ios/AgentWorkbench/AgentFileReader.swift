import Foundation
import PDFKit

struct AgentFileReader {
    static func read(from url: URL) throws -> AgentFileAttachment {
        let didStartAccess = url.startAccessingSecurityScopedResource()
        defer { if didStartAccess { url.stopAccessingSecurityScopedResource() } }

        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        guard attributes[.type] as? FileAttributeType == .typeRegular else {
            throw WorkspaceFolderError.unsupportedFile
        }

        let size = (attributes[.size] as? NSNumber)?.int64Value ?? 0
        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {
            guard size <= 10 * 1024 * 1024, let document = PDFDocument(url: url), let rawText = document.string else {
                throw WorkspaceFolderError.invalidText
            }
            let text = String(rawText.prefix(256_000))
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw WorkspaceFolderError.invalidText
            }
            return AgentFileAttachment(name: url.lastPathComponent, content: text)
        }

        let textExtensions: Set<String> = ["txt", "md", "json", "yaml", "yml", "csv", "swift", "py", "ts", "tsx", "js", "jsx", "html", "css", "xml", "plist", "log", "sh", "toml", "ini", "conf"]
        guard textExtensions.contains(ext) else { throw WorkspaceFolderError.unsupportedFile }
        guard size <= 256 * 1024 else { throw WorkspaceFolderError.fileTooLarge }

        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        guard let content = String(data: data, encoding: .utf8) else {
            throw WorkspaceFolderError.invalidText
        }
        return AgentFileAttachment(name: url.lastPathComponent, content: content)
    }
}

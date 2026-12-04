import Combine
import Foundation

struct WorkspaceFileEntry: Identifiable {
    let name: String
    let relativePath: String
    let isDirectory: Bool
    let size: Int64

    var id: String { relativePath }
}

enum WorkspaceFolderError: LocalizedError {
    case noFolder
    case accessDenied
    case pathOutsideWorkspace
    case unsupportedFile
    case fileTooLarge
    case invalidText
    case noTextFiles
    case invalidProjectName
    case projectAlreadyExists

    var errorDescription: String? {
        switch self {
        case .noFolder: return "Сначала выбери рабочую папку в разделе «Проекты»."
        case .accessDenied: return "iOS не разрешила открыть эту папку. Выбери её ещё раз через «Файлы»."
        case .pathOutsideWorkspace: return "Этот путь выходит за пределы выбранной папки."
        case .unsupportedFile: return "Пока можно открыть только обычные текстовые файлы."
        case .fileTooLarge: return "Для безопасного просмотра подходят файлы до 256 КБ."
        case .invalidText: return "Этот файл не удалось прочитать как UTF-8 текст."
        case .noTextFiles: return "В папке нет поддерживаемых текстовых файлов. Открой файл отдельно или выбери другую папку."
        case .invalidProjectName: return "Название проекта не должно содержать / или \\ и не может быть пустым."
        case .projectAlreadyExists: return "Папка проекта с таким названием уже существует."
        }
    }
}

@MainActor
final class WorkspaceFolderAccess: ObservableObject {
    @Published private(set) var folderName: String?
    @Published private(set) var projectFolders: [WorkspaceFileEntry] = []
    @Published var errorMessage: String?

    private let bookmarkKey = "selectedWorkspaceFolderBookmark"
    private var rootURL: URL?

    init() {
        restoreBookmark()
        if rootURL != nil {
            do {
                try reloadProjects()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func selectFolder(_ url: URL) throws {
        let didStartAccess = url.startAccessingSecurityScopedResource()
        defer { if didStartAccess { url.stopAccessingSecurityScopedResource() } }

        let entries = try listEntries(in: url, relativePath: "")
        rootURL = url
        folderName = url.lastPathComponent
        projectFolders = entries.filter(\.isDirectory)
        errorMessage = entries.isEmpty ? "Папка выбрана. Она пока пуста." : nil
        do {
            let bookmark = try url.bookmarkData(
                options: .minimalBookmark,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            UserDefaults.standard.set(bookmark, forKey: bookmarkKey)
        } catch {
            UserDefaults.standard.removeObject(forKey: bookmarkKey)
            errorMessage = "Папка выбрана на время этой сессии. При следующем запуске её нужно будет выбрать заново."
        }
    }

    func clearFolder() {
        UserDefaults.standard.removeObject(forKey: bookmarkKey)
        rootURL = nil
        folderName = nil
        projectFolders = []
        errorMessage = nil
    }

    func reloadProjects() throws {
        projectFolders = try list(relativePath: "").filter(\.isDirectory)
    }

    func createProjectFolder(_ rawName: String) throws {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name != ".", name != "..", !name.contains("/"), !name.contains("\\"), !name.unicodeScalars.contains(where: { $0.value == 0 }) else {
            throw WorkspaceFolderError.invalidProjectName
        }
        try withRoot { root in
            let destination = try safeURL(root: root, relativePath: name)
            guard !FileManager.default.fileExists(atPath: destination.path) else {
                throw WorkspaceFolderError.projectAlreadyExists
            }
            try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: false)
        }
        try reloadProjects()
    }

    func list(relativePath: String) throws -> [WorkspaceFileEntry] {
        try withRoot { root in
            let directory = try safeURL(root: root, relativePath: relativePath)
            return try listEntries(in: directory, relativePath: relativePath)
        }
    }

    func readText(relativePath: String) throws -> AgentFileAttachment {
        try withRoot { root in
            let url = try safeURL(root: root, relativePath: relativePath)
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            guard attributes[.type] as? FileAttributeType == .typeRegular else {
                throw WorkspaceFolderError.unsupportedFile
            }
            let size = (attributes[.size] as? NSNumber)?.int64Value ?? 0
            guard size <= 256 * 1024 else { throw WorkspaceFolderError.fileTooLarge }
            let data = try Data(contentsOf: url, options: .mappedIfSafe)
            guard let content = String(data: data, encoding: .utf8) else {
                throw WorkspaceFolderError.invalidText
            }
            return AgentFileAttachment(name: url.lastPathComponent, content: content)
        }
    }

    func readFolderText(relativePath: String) throws -> AgentFileAttachment {
        try withRoot { root in
            let selected = try safeURL(root: root, relativePath: relativePath)
            var collected: [String] = []
            var totalBytes = 0
            var skipped = 0
            var visited = 0
            let maximumFiles = 20
            let maximumBytes = 256 * 1024
            let maximumEntries = 500
            let textExtensions: Set<String> = ["txt", "md", "json", "yaml", "yml", "csv", "swift", "py", "ts", "tsx", "js", "jsx", "html", "css", "xml", "plist", "log", "sh", "toml", "ini", "conf"]

            @MainActor
            func collect(from directory: URL, relativeTo basePath: String, depth: Int) throws {
                guard depth <= 3, visited < maximumEntries else { return }
                for entry in try listEntries(in: directory, relativePath: basePath) {
                    visited += 1
                    guard visited <= maximumEntries else { return }
                    if entry.isDirectory {
                        guard depth < 3 else { continue }
                        let child = try safeURL(root: root, relativePath: entry.relativePath)
                        try collect(from: child, relativeTo: entry.relativePath, depth: depth + 1)
                        continue
                    }
                    guard textExtensions.contains(URL(fileURLWithPath: entry.name).pathExtension.lowercased()) else { continue }
                    guard collected.count < maximumFiles, entry.size <= Int64(maximumBytes - totalBytes) else {
                        skipped += 1
                        continue
                    }
                    let fileURL = try safeURL(root: root, relativePath: entry.relativePath)
                    let data = try Data(contentsOf: fileURL, options: .mappedIfSafe)
                    guard data.count <= maximumBytes - totalBytes,
                          let text = String(data: data, encoding: .utf8) else {
                        skipped += 1
                        continue
                    }
                    totalBytes += data.count
                    collected.append("===== \(entry.relativePath) =====\n\(text)")
                }
            }

            try collect(from: selected, relativeTo: relativePath, depth: 0)
            guard !collected.isEmpty else { throw WorkspaceFolderError.noTextFiles }
            if skipped > 0 || visited >= maximumEntries {
                collected.append("[Контекст ограничен: показаны подходящие текстовые файлы из выбранной папки.] ")
            }
            let name = relativePath.isEmpty ? (folderName ?? selected.lastPathComponent) : selected.lastPathComponent
            return AgentFileAttachment(name: "Папка: \(name)", content: collected.joined(separator: "\n\n"))
        }
    }

    func filzaURL(relativePath: String) throws -> URL {
        let fileURL = try withRoot { root in
            try safeURL(root: root, relativePath: relativePath)
        }
        var components = URLComponents()
        components.scheme = "filza"
        components.host = "view"
        components.path = fileURL.path
        guard let url = components.url else { throw WorkspaceFolderError.accessDenied }
        return url
    }

    private func restoreBookmark() {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return }
        do {
            var stale = false
            let url = try URL(
                resolvingBookmarkData: data,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &stale
            )
            rootURL = url
            folderName = url.lastPathComponent
            if stale, url.startAccessingSecurityScopedResource() {
                defer { url.stopAccessingSecurityScopedResource() }
                let refreshed = try url.bookmarkData(
                    options: .minimalBookmark,
                    includingResourceValuesForKeys: nil,
                    relativeTo: nil
                )
                UserDefaults.standard.set(refreshed, forKey: bookmarkKey)
            }
        } catch {
            UserDefaults.standard.removeObject(forKey: bookmarkKey)
            errorMessage = "Доступ к рабочей папке устарел. Выбери её заново через «Файлы»."
        }
    }

    private func withRoot<T>(_ action: (URL) throws -> T) throws -> T {
        guard let rootURL else { throw WorkspaceFolderError.noFolder }
        let didStartAccess = rootURL.startAccessingSecurityScopedResource()
        defer { if didStartAccess { rootURL.stopAccessingSecurityScopedResource() } }
        return try action(rootURL)
    }

    private func safeURL(root: URL, relativePath: String) throws -> URL {
        let resolvedRoot = root.resolvingSymlinksInPath().standardizedFileURL
        let candidate = resolvedRoot
            .appendingPathComponent(relativePath, isDirectory: false)
            .standardizedFileURL
            .resolvingSymlinksInPath()
        let rootPrefix = resolvedRoot.path.hasSuffix("/") ? resolvedRoot.path : resolvedRoot.path + "/"
        guard candidate.path == resolvedRoot.path || candidate.path.hasPrefix(rootPrefix) else {
            throw WorkspaceFolderError.pathOutsideWorkspace
        }
        return candidate
    }

    private func listEntries(in directory: URL, relativePath: String) throws -> [WorkspaceFileEntry] {
        let urls = try FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        )
        return try urls.map { url in
            let values = try url.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
            let childPath = relativePath.isEmpty
                ? url.lastPathComponent
                : relativePath + "/" + url.lastPathComponent
            return WorkspaceFileEntry(
                name: url.lastPathComponent,
                relativePath: childPath,
                isDirectory: values.isDirectory ?? false,
                size: Int64(values.fileSize ?? 0)
            )
        }
        .sorted {
            if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
            return $0.name.localizedStandardCompare($1.name) == .orderedAscending
        }
    }
}

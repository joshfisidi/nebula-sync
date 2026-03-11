import Foundation

final class Indexer {
    private let fileManager = FileManager.default

    func buildSnapshot(from root: URL, excludes: Set<String>) -> NodeSnapshot {
        return walk(url: root, root: root, excludes: excludes)
    }

    private func walk(url: URL, root: URL, excludes: Set<String>) -> NodeSnapshot {
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .nameKey])
        let isDirectory = values?.isDirectory ?? false
        let name = values?.name ?? url.lastPathComponent

        if !isDirectory {
            return NodeSnapshot(name: name, path: relativePath(url: url, root: root), isDirectory: false, children: [])
        }

        let contents = (try? fileManager.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey, .nameKey],
            options: [.skipsHiddenFiles]
        )) ?? []

        let filtered = contents.filter { child in
            !excludes.contains(child.lastPathComponent)
        }
        .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }

        let children = filtered.map { walk(url: $0, root: root, excludes: excludes) }

        return NodeSnapshot(
            name: name,
            path: relativePath(url: url, root: root),
            isDirectory: true,
            children: children
        )
    }

    private func relativePath(url: URL, root: URL) -> String {
        let absolute = url.path
        let base = root.path
        if absolute == base { return "." }
        if absolute.hasPrefix(base + "/") {
            return String(absolute.dropFirst(base.count + 1))
        }
        return absolute
    }
}

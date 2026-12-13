import Foundation

/// 分類フォルダ（Finder のフォルダとエイリアス）を読む。ファイルは何も変えない。
public enum ShelfReader {
    public static func read(root: URL, unsortedName: String, fileManager: FileManager = .default) throws -> Shelf {
        let entries: [URL]
        do {
            entries = try fileManager.contentsOfDirectory(
                at: root, includingPropertiesForKeys: [.isDirectoryKey, .isAliasFileKey], options: [.skipsHiddenFiles]
            )
        } catch {
            throw ShelfError.unreadable(error.localizedDescription)
        }

        let unsortedFolderName = NameRules.sanitize(unsortedName)
        var groups: [ShelfGroup] = []
        var loose: [ShelfItem] = []

        for entry in entries {
            if AliasWriter.isAlias(entry) {
                loose.append(item(for: entry, fileManager: fileManager))
            } else if isFolder(entry) {
                // フォルダの中は1段だけ読む。エイリアスでない物（書類など）は並べない。
                let children = (try? fileManager.contentsOfDirectory(
                    at: entry, includingPropertiesForKeys: [.isAliasFileKey], options: [.skipsHiddenFiles]
                )) ?? []
                let items = children.filter(AliasWriter.isAlias).map { item(for: $0, fileManager: fileManager) }
                if sameName(entry.lastPathComponent, unsortedFolderName) {
                    loose.append(contentsOf: items)
                } else if !items.isEmpty {
                    groups.append(ShelfGroup(name: entry.lastPathComponent, url: entry, items: sorted(items)))
                }
            }
        }

        groups.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return Shelf(groups: groups, loose: sorted(loose))
    }

    private static func item(for alias: URL, fileManager: FileManager) -> ShelfItem {
        var target = try? AliasWriter.resolve(alias)
        if let found = target, !fileManager.fileExists(atPath: found.path) { target = nil }
        let name = alias.pathExtension.lowercased() == "alias"
            ? alias.deletingPathExtension().lastPathComponent : alias.lastPathComponent
        return ShelfItem(name: name, aliasURL: alias, appURL: target)
    }

    private static func isFolder(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
    }

    /// ファイル名は、濁点などの持ち方（合成・分解）が違っても同じ名前として比べる。
    private static func sameName(_ a: String, _ b: String) -> Bool {
        a.precomposedStringWithCanonicalMapping == b.precomposedStringWithCanonicalMapping
    }

    private static func sorted(_ items: [ShelfItem]) -> [ShelfItem] {
        items.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

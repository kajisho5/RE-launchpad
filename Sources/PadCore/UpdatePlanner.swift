import Foundation

/// 前回からの変わりを調べて、更新計画を作る。ファイルは何も変えない。
public enum UpdatePlanner {
    public static func plan(
        root: URL,
        manifest: Manifest,
        installed: [InstalledApp],
        unsortedName: String,
        fileManager: FileManager = .default
    ) -> UpdatePlan {
        let seen = Set(manifest.seen.map { $0.lowercased() })
        let unsortedFolderName = NameRules.sanitize(unsortedName)
        let unsorted = root.appendingPathComponent(unsortedFolderName, isDirectory: true)

        // 足すもの：目印の一覧に無いアプリ
        var taken = Set(((try? fileManager.contentsOfDirectory(atPath: unsorted.path)) ?? []).map { $0.lowercased() })
        var listed = Set<String>()
        let additions = installed
            .filter { !seen.contains($0.bundleID.lowercased()) && listed.insert($0.bundleID.lowercased()).inserted }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .map { app in
                PlannedItem(
                    name: NameRules.unique(NameRules.sanitize(app.name), taken: &taken),
                    bundleID: app.bundleID,
                    target: app.url
                )
            }

        // 片付けるもの：書き出し先の中（Finder で動かした先も含む）で、指す先のアプリが無くなったエイリアス
        var removals: [StaleAlias] = []
        if let walker = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: [.isAliasFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) {
            for case let url as URL in walker where AliasWriter.isAlias(url) {
                let stale = StaleRule.isStale(
                    originalPath: AliasWriter.originalPath(of: url),
                    exists: { fileManager.fileExists(atPath: $0) },
                    resolves: {
                        guard let target = try? AliasWriter.resolve(url) else { return false }
                        return fileManager.fileExists(atPath: target.path)
                    }
                )
                if stale {
                    removals.append(StaleAlias(
                        url: url,
                        name: url.deletingPathExtension().lastPathComponent,
                        folderName: url.deletingLastPathComponent().lastPathComponent
                    ))
                }
            }
        }
        removals.sort { $0.url.path.localizedStandardCompare($1.url.path) == .orderedAscending }

        return UpdatePlan(root: root, unsortedName: unsortedFolderName, additions: additions, removals: removals)
    }
}

/// 「消えたアプリのエイリアス」と言い切れるかどうかの決まり。迷ったら片付けない側に倒す。
public enum StaleRule {
    public static func isStale(
        originalPath: String?,
        exists: (String) -> Bool,
        resolves: () -> Bool
    ) -> Bool {
        // どこを指していたか読めないものには触らない
        guard let path = originalPath, !path.isEmpty else { return false }
        // アプリを指すエイリアスだけを相手にする（利用者が置いた書類などのエイリアスには触らない）
        guard path.lowercased().hasSuffix(".app") else { return false }
        // 元の場所にまだある
        if exists(path) { return false }
        // 外付けディスクの上にあって、そのディスクがつながっていないだけ
        let parts = path.split(separator: "/")
        if parts.count >= 2, parts[0] == "Volumes", !exists("/Volumes/" + parts[1]) { return false }
        // 別の場所に動かされていて、エイリアスが追いかけられる
        if resolves() { return false }
        return true
    }
}

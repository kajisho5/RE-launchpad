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

        // 書き出し先の中のエイリアスを全部見る。指しているアプリの場所と、指す先が無くなったエイリアスを集める
        var pointed = Set<String>()
        var removals: [StaleAlias] = []
        if let walker = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: [.isAliasFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) {
            for case let url as URL in walker where AliasWriter.isAlias(url) {
                let original = AliasWriter.originalPath(of: url)
                if let original, !original.isEmpty { pointed.insert(canonical(original)) }
                if let target = try? AliasWriter.resolve(url) { pointed.insert(canonical(target.path)) }
                let stale = StaleRule.isStale(
                    originalPath: original,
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

        // 足すもの：目印の一覧に無いアプリ。すでにエイリアスがあるアプリは二重に足さない
        var taken = Set(((try? fileManager.contentsOfDirectory(atPath: unsorted.path)) ?? []).map { $0.lowercased() })
        var listed = Set<String>()
        let additions = installed
            .filter { !seen.contains($0.bundleID.lowercased()) && !pointed.contains(canonical($0.url.path)) }
            .filter { listed.insert($0.bundleID.lowercased()).inserted }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .map { app in
                PlannedItem(
                    name: NameRules.unique(NameRules.sanitize(app.name), taken: &taken),
                    bundleID: app.bundleID,
                    target: app.url
                )
            }

        // 次の「見たアプリ」は、いま入っているアプリ。消えたアプリは外す（入れ直したら、また足せるように）。
        // アプリが1つも見つからないのは置き場を読めなかったときなので、前の一覧をそのまま残す。
        let nextSeen = installed.isEmpty ? seen : Set(installed.map { $0.bundleID.lowercased() })

        return UpdatePlan(
            root: root, unsortedName: unsortedFolderName, additions: additions, removals: removals,
            seen: nextSeen.sorted()
        )
    }

    /// 場所の書き方のゆれ（/var と /private/var など）をそろえる。
    private static func canonical(_ path: String) -> String {
        URL(fileURLWithPath: path).resolvingSymlinksInPath().path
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

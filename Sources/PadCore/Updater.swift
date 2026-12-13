import Foundation

public enum UpdateError: Error, Equatable, Sendable {
    /// 途中で失敗した。それまでに済んだ分はそのまま。
    case failed(added: Int, removed: Int, path: String, reason: String)
}

/// 更新計画どおりに、「未分類」へエイリアスを足し、消えたアプリのエイリアスをゴミ箱に入れる。
public enum Updater {
    public static func run(
        _ plan: UpdatePlan,
        manifest: Manifest,
        fileManager: FileManager = .default
    ) throws -> UpdateResult {
        var added = 0
        var removed = 0
        var current = plan.root
        do {
            if !plan.additions.isEmpty {
                let unsorted = plan.root.appendingPathComponent(plan.unsortedName, isDirectory: true)
                current = unsorted
                try fileManager.createDirectory(at: unsorted, withIntermediateDirectories: true)
                for item in plan.additions {
                    guard let target = item.target else { continue }
                    current = unsorted.appendingPathComponent(item.name, isDirectory: false)
                    try AliasWriter.write(target: target, at: current)
                    added += 1
                }
            }
            for alias in plan.removals {
                current = alias.url
                // 計画を作ってから実行までの間に変わっていないか確かめ直す
                guard AliasWriter.isAlias(alias.url) else { continue }
                try fileManager.trashItem(at: alias.url, resultingItemURL: nil)
                removed += 1
            }
            var next = manifest
            next.seen = Set(manifest.seen.map { $0.lowercased() })
                .union(plan.additions.map { $0.bundleID.lowercased() })
                .sorted()
            next.updatedAt = Date()
            current = Manifest.url(in: plan.root)
            try next.save(to: plan.root)
        } catch {
            throw UpdateError.failed(
                added: added, removed: removed, path: current.path, reason: error.localizedDescription
            )
        }
        return UpdateResult(root: plan.root, added: added, removed: removed)
    }
}

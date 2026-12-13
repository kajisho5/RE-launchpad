import Foundation

/// `items` の親子と並び順から、フォルダ → アプリ の形を組み立てる。
///
/// 種類の番号（`items.type`）には頼らない。`apps` 表にあればアプリ、
/// `groups` 表にあって名前が付いていればフォルダ、と表のつながりで判定する。
/// ページ（名前の無いグループ）は素通りするので、ページ分けは自然に無くなる。
enum TreeBuilder {
    struct Item {
        let id: Int64
        let parent: Int64?
        let ordering: Int64
    }

    static func build(items: [Item], apps: [Int64: RecordApp], groupTitles: [Int64: String]) -> PadRecord {
        let byID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        /// 自分から根まで。親子が輪になっていたら、そこで打ち切る。
        func chain(from id: Int64) -> [Item] {
            var result: [Item] = []
            var visited = Set<Int64>()
            var current: Int64? = id
            while let key = current, let item = byID[key], visited.insert(key).inserted {
                result.append(item)
                current = item.parent
            }
            return result
        }

        /// 根からの並び順の列。これを辞書式に比べると、画面で見えていた順になる。
        func sortKey(_ chain: [Item]) -> [Int64] {
            chain.reversed().map(\.ordering) + [chain.first?.id ?? 0]
        }

        struct Placed {
            let app: RecordApp
            let key: [Int64]
        }

        var inFolder: [Int64: [Placed]] = [:]
        var loose: [Placed] = []

        for (id, app) in apps {
            let path = chain(from: id)
            guard !path.isEmpty else { continue } // items に無いアプリは、どこにも並んでいなかった
            let placed = Placed(app: app, key: sortKey(path))
            if let folder = path.dropFirst().first(where: { groupTitles[$0.id] != nil }) {
                inFolder[folder.id, default: []].append(placed)
            } else {
                loose.append(placed)
            }
        }

        let folders = inFolder
            .map { id, members in (key: sortKey(chain(from: id)), id: id, members: members) }
            .sorted { $0.key.lexicographicallyPrecedes($1.key) }
            .map { entry in
                RecordFolder(
                    title: groupTitles[entry.id] ?? "",
                    apps: entry.members.sorted { $0.key.lexicographicallyPrecedes($1.key) }.map(\.app)
                )
            }

        return PadRecord(
            folders: folders,
            looseApps: loose.sorted { $0.key.lexicographicallyPrecedes($1.key) }.map(\.app)
        )
    }
}

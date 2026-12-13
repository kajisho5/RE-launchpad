import Foundation

/// 記録と、いま入っているアプリから、書き出し計画を作る。ファイルは何も作らない。
public enum ExportPlanner {
    public static func plan(
        record: PadRecord,
        installed: [InstalledApp],
        root: URL,
        unsortedName: String,
        fileManager: FileManager = .default
    ) -> ExportPlan {
        var installedByID: [String: InstalledApp] = [:]
        for app in installed where installedByID[app.bundleID.lowercased()] == nil {
            installedByID[app.bundleID.lowercased()] = app
        }

        // 同じ名前のフォルダは1つにまとめる（Launchpad では同じ名前を付けられた）
        var order: [String] = []
        var members: [String: [RecordApp]] = [:]
        var displayName: [String: String] = [:]
        for folder in record.folders {
            let name = NameRules.sanitize(folder.title)
            let key = name.lowercased()
            if members[key] == nil {
                order.append(key)
                displayName[key] = name
            }
            members[key, default: []].append(contentsOf: folder.apps)
        }

        var foldered = Set<String>()
        for apps in members.values {
            for app in apps { foldered.insert(app.bundleID.lowercased()) }
        }

        // 「未分類」：入っているアプリのうち、どのフォルダにも入っていないもの
        let unsortedApps = installed
            .filter { !foldered.contains($0.bundleID.lowercased()) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .map { RecordApp(title: $0.name, bundleID: $0.bundleID) }
        let unsortedKey = NameRules.sanitize(unsortedName).lowercased()
        if !unsortedApps.isEmpty {
            if members[unsortedKey] == nil {
                order.append(unsortedKey)
                displayName[unsortedKey] = NameRules.sanitize(unsortedName)
            }
            members[unsortedKey, default: []].append(contentsOf: unsortedApps)
        }

        // 書き出し先の様子
        var isDirectory: ObjCBool = false
        let rootExists = fileManager.fileExists(atPath: root.path, isDirectory: &isDirectory)
        let rootIsFile = rootExists && !isDirectory.boolValue
        let existing: Set<String> = rootExists && !rootIsFile
            ? Set(((try? fileManager.contentsOfDirectory(atPath: root.path)) ?? []).map { $0.lowercased() })
            : []

        var folders: [PlannedFolder] = []
        var conflicts: [String] = []
        for key in order {
            let name = displayName[key] ?? key
            var taken = Set<String>()
            var listed = Set<String>()
            var items: [PlannedItem] = []
            for app in members[key] ?? [] {
                guard listed.insert(app.bundleID.lowercased()).inserted else { continue }
                let itemName = NameRules.unique(NameRules.sanitize(app.title), taken: &taken)
                items.append(PlannedItem(
                    name: itemName, bundleID: app.bundleID, target: installedByID[app.bundleID.lowercased()]?.url
                ))
            }
            let clash = existing.contains(key)
            if clash { conflicts.append(name) }
            folders.append(PlannedFolder(name: name, items: items, isUnsorted: key == unsortedKey, conflicts: clash))
        }

        let problem: DestinationProblem?
        if rootIsFile {
            problem = .notADirectory
        } else if !conflicts.isEmpty {
            problem = .existingFolders(conflicts)
        } else {
            problem = nil
        }

        var seen = Set(installed.map { $0.bundleID.lowercased() })
        for app in record.looseApps { seen.insert(app.bundleID.lowercased()) }
        seen.formUnion(foldered)

        return ExportPlan(root: root, folders: folders, problem: problem, seen: seen.sorted())
    }
}

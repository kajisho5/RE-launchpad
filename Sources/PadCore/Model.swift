import Foundation

/// 昔の記録に載っていたアプリ。
public struct RecordApp: Sendable, Equatable {
    public let title: String
    public let bundleID: String

    public init(title: String, bundleID: String) {
        self.title = title
        self.bundleID = bundleID
    }
}

/// 昔の記録に載っていたフォルダ。中のページ分けは無くして1つにまとめてある。
public struct RecordFolder: Sendable, Equatable {
    public let title: String
    public let apps: [RecordApp]

    public init(title: String, apps: [RecordApp]) {
        self.title = title
        self.apps = apps
    }
}

/// 昔の記録から読み取った分類。
public struct PadRecord: Sendable, Equatable {
    public let folders: [RecordFolder]
    /// フォルダに入れていなかったアプリ。
    public let looseApps: [RecordApp]

    public init(folders: [RecordFolder], looseApps: [RecordApp]) {
        self.folders = folders
        self.looseApps = looseApps
    }
}

/// いまこの Mac に入っているアプリ。
public struct InstalledApp: Sendable, Equatable {
    public let name: String
    public let bundleID: String
    public let url: URL

    public init(name: String, bundleID: String, url: URL) {
        self.name = name
        self.bundleID = bundleID
        self.url = url
    }
}

/// 作る予定のエイリアス1つ。`target` が nil なら、アプリが見つからないので作らない。
public struct PlannedItem: Sendable, Equatable, Identifiable {
    public let name: String
    public let bundleID: String
    public let target: URL?

    public var id: String { bundleID + "|" + name }

    public init(name: String, bundleID: String, target: URL?) {
        self.name = name
        self.bundleID = bundleID
        self.target = target
    }
}

/// 作る予定のフォルダ1つ。
public struct PlannedFolder: Sendable, Equatable, Identifiable {
    public let name: String
    public let items: [PlannedItem]
    /// 「未分類」のフォルダかどうか。
    public let isUnsorted: Bool
    /// 書き出し先に同じ名前がすでにあるかどうか。
    public let conflicts: Bool

    public var id: String { name }
    public var aliasCount: Int { items.count(where: { $0.target != nil }) }
    public var missingCount: Int { items.count(where: { $0.target == nil }) }

    public init(name: String, items: [PlannedItem], isUnsorted: Bool, conflicts: Bool) {
        self.name = name
        self.items = items
        self.isUnsorted = isUnsorted
        self.conflicts = conflicts
    }
}

/// 書き出し先に問題があって、作り始められない理由。
public enum DestinationProblem: Sendable, Equatable {
    /// 書き出し先の名前で、フォルダではないものがすでにある。
    case notADirectory
    /// 書き出し先に、同じ名前のフォルダなどがすでにある。
    case existingFolders([String])
}

/// 書き出し計画。`problem` が nil のときだけ実行できる。
public struct ExportPlan: Sendable, Equatable {
    public let root: URL
    public let folders: [PlannedFolder]
    public let problem: DestinationProblem?
    /// 目印のファイルに「見たアプリ」として書く Bundle ID。
    public let seen: [String]

    public var aliasCount: Int { folders.reduce(0) { $0 + $1.aliasCount } }
    public var missingCount: Int { folders.reduce(0) { $0 + $1.missingCount } }
    public var canExport: Bool { problem == nil && !folders.isEmpty }

    public init(root: URL, folders: [PlannedFolder], problem: DestinationProblem?, seen: [String]) {
        self.root = root
        self.folders = folders
        self.problem = problem
        self.seen = seen
    }
}

public struct ExportResult: Sendable, Equatable {
    public let root: URL
    public let foldersCreated: Int
    public let aliasesCreated: Int
}

/// 指す先のアプリが無くなったエイリアス。
public struct StaleAlias: Sendable, Equatable, Identifiable {
    public let url: URL
    public let name: String
    public let folderName: String

    public var id: String { url.path }

    public init(url: URL, name: String, folderName: String) {
        self.url = url
        self.name = name
        self.folderName = folderName
    }
}

/// 更新計画。足すものと、片付けるもの。
public struct UpdatePlan: Sendable, Equatable {
    public let root: URL
    public let unsortedName: String
    public let additions: [PlannedItem]
    public let removals: [StaleAlias]
    /// 更新のあと、目印のファイルに「見たアプリ」として書く Bundle ID。
    public let seen: [String]

    public var isEmpty: Bool { additions.isEmpty && removals.isEmpty }

    public init(root: URL, unsortedName: String, additions: [PlannedItem], removals: [StaleAlias], seen: [String]) {
        self.root = root
        self.unsortedName = unsortedName
        self.additions = additions
        self.removals = removals
        self.seen = seen
    }
}

public struct UpdateResult: Sendable, Equatable {
    public let root: URL
    public let added: Int
    public let removed: Int
}

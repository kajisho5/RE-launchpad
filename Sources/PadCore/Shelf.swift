import Foundation

/// 分類フォルダの中のアプリ1つ（エイリアス1つ）。
public struct ShelfItem: Sendable, Equatable, Identifiable {
    /// 表示する名前（エイリアスのファイル名）。
    public var name: String
    public var aliasURL: URL
    /// エイリアスが指すアプリ。無くなっていれば nil。
    public var appURL: URL?

    public var id: String { aliasURL.path }

    public init(name: String, aliasURL: URL, appURL: URL?) {
        self.name = name
        self.aliasURL = aliasURL
        self.appURL = appURL
    }
}

/// 分類1つ（フォルダ1つ）。
public struct ShelfGroup: Sendable, Equatable, Identifiable {
    public var name: String
    public var url: URL
    /// 名前順。
    public var items: [ShelfItem]

    public var id: String { url.path }
    public var missingCount: Int { items.count { $0.appURL == nil } }

    public init(name: String, url: URL, items: [ShelfItem]) {
        self.name = name
        self.url = url
        self.items = items
    }
}

/// 分類フォルダを読んだ結果。
public struct Shelf: Sendable, Equatable {
    /// 名前順。「未分類」は入れない。中身が空のフォルダも入れない。
    public var groups: [ShelfGroup]
    /// 「未分類」の中身と、分類フォルダの直下に置かれたエイリアス。名前順。
    public var loose: [ShelfItem]

    public var isEmpty: Bool { groups.isEmpty && loose.isEmpty }

    public init(groups: [ShelfGroup], loose: [ShelfItem]) {
        self.groups = groups
        self.loose = loose
    }
}

public enum ShelfError: Error, Equatable, Sendable {
    /// 分類フォルダを読めない（権限が無い、フォルダではない、など）。
    case unreadable(String)
}

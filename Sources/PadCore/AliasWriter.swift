import Foundation

public enum AliasError: Error, Equatable, Sendable {
    /// 書いたはずのエイリアスが見当たらない。
    case notCreated(String)
}

/// Finder のエイリアスを作る・読む。Apple 公式の方法（ブックマークデータの書き出し）を使う。
public enum AliasWriter {
    /// `target` を指すエイリアスを `location` に作り、実際にできたファイルの場所を返す。
    @discardableResult
    public static func write(target: URL, at location: URL) throws -> URL {
        let fileManager = FileManager.default
        let folder = location.deletingLastPathComponent()
        let before = Set((try? fileManager.contentsOfDirectory(atPath: folder.path)) ?? [])

        let data = try target.bookmarkData(
            options: [.suitableForBookmarkFile], includingResourceValuesForKeys: nil, relativeTo: nil
        )
        try URL.writeBookmarkData(data, to: location)

        // OS が拡張子を付け替えることがあるので、実際に増えたファイルを確かめる
        if fileManager.fileExists(atPath: location.path) { return location }
        let after = Set((try? fileManager.contentsOfDirectory(atPath: folder.path)) ?? [])
        let added = after.subtracting(before)
        guard added.count == 1, let name = added.first else {
            throw AliasError.notCreated(location.path)
        }
        return folder.appendingPathComponent(name)
    }

    public static func isAlias(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isAliasFileKey]).isAliasFile) ?? false
    }

    /// エイリアスが指す先。指す先が無くなっていればエラー。ディスクを勝手につないだり、窓を出したりはしない。
    public static func resolve(_ url: URL) throws -> URL {
        try URL(resolvingAliasFileAt: url, options: [.withoutUI, .withoutMounting])
    }

    /// エイリアスを作ったときに指していた場所（文字のまま）。指す先が無くなっていても読める。
    public static func originalPath(of url: URL) -> String? {
        guard let data = try? URL.bookmarkData(withContentsOf: url),
              let values = URL.resourceValues(forKeys: [.pathKey], fromBookmarkData: data)
        else { return nil }
        return values.path
    }
}

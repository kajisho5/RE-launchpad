import Foundation

public enum ManifestError: Error, Equatable, Sendable {
    /// 目印のファイルはあるが、中身が読めない。
    case corrupt(String)
}

/// 書き出し先に置く目印のファイル。「このフォルダは RE-launchpad が作った」ことと、
/// これまでに見たアプリの一覧を覚えておく。
public struct Manifest: Codable, Equatable, Sendable {
    public static let fileName = ".re-launchpad.json"

    public var version: Int
    /// これまでに見たアプリの Bundle ID。ここに無いアプリが「新しく入れたアプリ」。
    public var seen: [String]
    public var createdAt: Date
    public var updatedAt: Date

    public init(seen: [String], createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.version = 1
        self.seen = seen
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public static func url(in root: URL) -> URL {
        root.appendingPathComponent(fileName, isDirectory: false)
    }

    public static func exists(in root: URL) -> Bool {
        FileManager.default.fileExists(atPath: url(in: root).path)
    }

    /// 目印が無ければ nil。あるのに読めなければエラー。
    public static func load(from root: URL) throws -> Manifest? {
        let file = url(in: root)
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(Manifest.self, from: Data(contentsOf: file))
        } catch {
            throw ManifestError.corrupt(error.localizedDescription)
        }
    }

    public func save(to root: URL) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(self).write(to: Self.url(in: root), options: .atomic)
    }
}

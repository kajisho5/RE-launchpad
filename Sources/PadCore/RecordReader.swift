import Foundation
import SQLite3

public enum RecordError: Error, Equatable, Sendable {
    /// その場所にファイルが無い。
    case notFound
    /// ファイルはあるが開けない・読めない（理由つき）。
    case unreadable(String)
    /// 開けたが、Launchpad の記録の形をしていない（理由つき）。
    case unexpectedSchema(String)
}

/// 昔の記録を読む。元のファイルは開かず、一時フォルダに取った写しだけを開く。
public enum RecordReader {
    public static func read(from url: URL, fileManager: FileManager = .default) throws -> PadRecord {
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: url.path, isDirectory: &isDirectory), !isDirectory.boolValue else {
            throw RecordError.notFound
        }

        let work = fileManager.temporaryDirectory
            .appendingPathComponent("re-launchpad-\(UUID().uuidString)", isDirectory: true)
        do {
            try fileManager.createDirectory(at: work, withIntermediateDirectories: true)
        } catch {
            throw RecordError.unreadable(error.localizedDescription)
        }
        defer { try? fileManager.removeItem(at: work) }

        let copy = work.appendingPathComponent("db")
        do {
            try fileManager.copyItem(at: url, to: copy)
            // まだ本体に書き込まれていない分（-wal）と、その索引（-shm）も一緒に写す
            for suffix in ["-wal", "-shm"] {
                let side = URL(fileURLWithPath: url.path + suffix)
                if fileManager.fileExists(atPath: side.path) {
                    try fileManager.copyItem(at: side, to: URL(fileURLWithPath: copy.path + suffix))
                }
            }
            // 元が「読み出し専用」（バックアップから戻したファイルなど）だと、写しも読み出し専用になって開けないことがある。
            // 写しは自分の物なので、読み書きできるようにしておく。
            for suffix in ["", "-wal", "-shm"] where fileManager.fileExists(atPath: copy.path + suffix) {
                try fileManager.setAttributes([.posixPermissions: 0o600], ofItemAtPath: copy.path + suffix)
            }
        } catch {
            throw RecordError.unreadable(error.localizedDescription)
        }

        // 写しは自分の物なので読み書き可で開く（-wal の中身を読むのに必要）。元のファイルには触らない。
        let database = try Database(path: copy.path)

        var tables = Set<String>()
        do {
            try database.rows("SELECT name FROM sqlite_master WHERE type = 'table'") { row in
                if let name = row.text(0) { tables.insert(name.lowercased()) }
            }
        } catch let error as DatabaseError {
            throw RecordError.unreadable(error.message)
        }
        let needed = ["apps", "groups", "items"]
        let missing = needed.filter { !tables.contains($0) }
        guard missing.isEmpty else {
            throw RecordError.unexpectedSchema("missing table: " + missing.joined(separator: ", "))
        }

        var items: [TreeBuilder.Item] = []
        var apps: [Int64: RecordApp] = [:]
        var groupTitles: [Int64: String] = [:]
        do {
            try database.rows("SELECT rowid, parent_id, ordering FROM items") { row in
                guard let id = row.int(0) else { return }
                items.append(TreeBuilder.Item(id: id, parent: row.int(1), ordering: row.int(2) ?? 0))
            }
            try database.rows("SELECT item_id, title, bundleid FROM apps") { row in
                guard let id = row.int(0), let bundleID = row.text(2), !bundleID.isEmpty else { return }
                let title = row.text(1) ?? ""
                apps[id] = RecordApp(title: title.isEmpty ? bundleID : title, bundleID: bundleID)
            }
            try database.rows("SELECT item_id, title FROM groups") { row in
                guard let id = row.int(0), let title = row.text(1) else { return }
                if !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { groupTitles[id] = title }
            }
        } catch let error as DatabaseError {
            throw RecordError.unexpectedSchema(error.message)
        }

        return TreeBuilder.build(items: items, apps: apps, groupTitles: groupTitles)
    }
}

struct DatabaseError: Error {
    let message: String
}

/// OS 付属の SQLite を使う、最小限の読み取り役。
final class Database {
    private var handle: OpaquePointer?

    init(path: String) throws {
        let code = sqlite3_open_v2(path, &handle, SQLITE_OPEN_READWRITE, nil)
        guard code == SQLITE_OK else {
            let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "sqlite error \(code)"
            sqlite3_close(handle)
            handle = nil
            throw RecordError.unreadable(message)
        }
    }

    deinit {
        sqlite3_close(handle)
    }

    private var lastMessage: String {
        handle.map { String(cString: sqlite3_errmsg($0)) } ?? "sqlite error"
    }

    func rows(_ sql: String, _ body: (Row) -> Void) throws {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw DatabaseError(message: lastMessage)
        }
        defer { sqlite3_finalize(statement) }
        while true {
            let code = sqlite3_step(statement)
            if code == SQLITE_ROW {
                body(Row(statement: statement))
            } else if code == SQLITE_DONE {
                return
            } else {
                throw DatabaseError(message: lastMessage)
            }
        }
    }

    struct Row {
        let statement: OpaquePointer

        func int(_ column: Int32) -> Int64? {
            sqlite3_column_type(statement, column) == SQLITE_NULL ? nil : sqlite3_column_int64(statement, column)
        }

        func text(_ column: Int32) -> String? {
            guard let pointer = sqlite3_column_text(statement, column) else { return nil }
            return String(cString: pointer)
        }
    }
}

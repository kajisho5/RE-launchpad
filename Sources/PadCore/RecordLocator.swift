import Foundation

/// 昔の Launchpad の記録がふつう置かれている場所を求める。
public enum RecordLocator {
    /// 記録ファイルの場所。OS から利用者ごとのフォルダを聞けなかったら nil。
    public static func defaultRecordURL() -> URL? {
        let size = confstr(_CS_DARWIN_USER_DIR, nil, 0)
        guard size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard confstr(_CS_DARWIN_USER_DIR, &buffer, size) > 0 else { return nil }
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        var directory = String(decoding: bytes, as: UTF8.self)
        guard !directory.isEmpty else { return nil }
        if !directory.hasPrefix("/private/") { directory = "/private" + directory }
        return URL(fileURLWithPath: directory, isDirectory: true)
            .appendingPathComponent("com.apple.dock.launchpad", isDirectory: true)
            .appendingPathComponent("db", isDirectory: true)
            .appendingPathComponent("db", isDirectory: false)
    }
}

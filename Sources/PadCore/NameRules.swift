import Foundation

/// フォルダ名・ファイル名の決まり。
public enum NameRules {
    /// ファイル名に使えない文字を置き換える。空になったら "-" にする。
    public static func sanitize(_ raw: String) -> String {
        var name = raw
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        // 先頭の "." は Finder で見えなくなるので外す
        while name.hasPrefix(".") { name.removeFirst() }
        return name.isEmpty ? "-" : name
    }

    /// 同じ場所で名前が重ならないようにする。2つ目以降は「名前 2」「名前 3」…。
    /// 大文字と小文字は同じ名前として扱う（Mac のディスクのふつうの設定に合わせる）。
    public static func unique(_ name: String, taken: inout Set<String>) -> String {
        var candidate = name
        var number = 2
        while taken.contains(candidate.lowercased()) {
            candidate = "\(name) \(number)"
            number += 1
        }
        taken.insert(candidate.lowercased())
        return candidate
    }
}

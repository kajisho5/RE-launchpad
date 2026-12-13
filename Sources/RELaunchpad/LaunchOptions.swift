import Foundation

/// 起動時の指定。ふだんは何も指定しない。自動テストでは、記録・書き出し先・アプリ置き場を差し替える。
/// （`-recordPath /x` のように起動引数で渡すと、UserDefaults から読める）
struct LaunchOptions: Sendable {
    var recordURL: URL?
    var rootURL: URL?
    var appRoots: [URL]?
    /// 確かめる画面で止まらず、そのまま実行する（自動テスト用）。
    var runsAutomatically: Bool
    var appearance: String?
    /// 分類フォルダがあっても、ひらく画面ではなく、記録を読む・更新する窓を出す（自動テスト用）。
    var opensSetup: Bool
    /// ひらく画面で、この名前のアプリを自動で押す（自動テスト用）。
    var launchItem: String?
    /// 新しいバージョンを調べない（自動テスト用。画面を撮っている最中に、更新の窓が出ないように）。
    var skipsUpdateCheck: Bool
    /// 起動してすぐ新しいバージョンを調べ、人に聞かずに入れ替える（自動アップデートの通し確認用）。
    var installsUpdateNow: Bool

    static let rootKey = "rootPath"

    static func current(defaults: UserDefaults = .standard) -> LaunchOptions {
        func url(_ key: String) -> URL? {
            guard let path = defaults.string(forKey: key), !path.isEmpty else { return nil }
            return URL(fileURLWithPath: (path as NSString).expandingTildeInPath)
        }
        let roots = defaults.string(forKey: "appDirs")?
            .split(separator: ":").map { URL(fileURLWithPath: String($0), isDirectory: true) }
        return LaunchOptions(
            recordURL: url("recordPath"),
            rootURL: url(rootKey),
            appRoots: (roots?.isEmpty ?? true) ? nil : roots,
            runsAutomatically: defaults.bool(forKey: "auto"),
            appearance: defaults.string(forKey: "appearance"),
            opensSetup: defaults.bool(forKey: "setup"),
            launchItem: defaults.string(forKey: "launchItem"),
            skipsUpdateCheck: defaults.bool(forKey: "skipUpdateCheck"),
            installsUpdateNow: defaults.bool(forKey: "installUpdateNow")
        )
    }
}

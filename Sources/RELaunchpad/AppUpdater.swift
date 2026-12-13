import AppKit
import Sparkle

/// 自動アップデート。中身は Sparkle に任せる（更新ファイルの取得、署名の確かめ、入れ替え、開き直し）。
/// ここで決めるのは「いつ調べるか」と「ひらく画面の邪魔をしないこと」だけ。
@MainActor
final class AppUpdater: NSObject, SPUUpdaterDelegate {
    private var controller: SPUStandardUpdaterController?
    private let defaults: UserDefaults
    private let installsNow: Bool

    /// ひらく画面を出している間は true。Sparkle の窓が勝手に出ないようにする。
    var holdsBackWindows = false
    /// 新しいバージョンが見つかったとき（ひらく画面の知らせに使う）。
    var onFoundUpdate: ((String) -> Void)?

    private static let probeDateKey = "updateProbeDate"
    private static let pendingVersionKey = "updatePendingVersion"
    /// ひらく画面から新しいバージョンを調べる間隔。
    private static let probeInterval: TimeInterval = 60 * 60 * 24

    init(defaults: UserDefaults = .standard, installsNow: Bool) {
        self.defaults = defaults
        self.installsNow = installsNow
    }

    var checkAction: Selector { #selector(SPUStandardUpdaterController.checkForUpdates(_:)) }
    var checkTarget: AnyObject? { controller }

    /// 前に見つけてある、まだ入れていない新しいバージョン。
    var pendingVersion: String? {
        guard let version = defaults.string(forKey: Self.pendingVersionKey),
              version.compare(Self.currentVersion, options: .numeric) == .orderedDescending
        else { return nil }
        return version
    }

    private static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    func start() {
        let controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: self, userDriverDelegate: nil)
        self.controller = controller
        if installsNow {
            // 自動アップデートの通し確認用：すぐ調べて、人に聞かずに入れ替える
            controller.updater.automaticallyDownloadsUpdates = true
            controller.updater.checkForUpdatesInBackground()
        }
    }

    /// ひらく画面用。窓は出さずに、新しいバージョンがあるかだけを調べる（1日に1回まで）。
    func probeIfDue() {
        guard let updater = controller?.updater else { return }
        if let last = defaults.object(forKey: Self.probeDateKey) as? Date,
           Date().timeIntervalSince(last) < Self.probeInterval, Date() >= last {
            return
        }
        updater.checkForUpdateInformation()
    }

    /// 利用者が押したとき。Sparkle のいつもの窓を出す。
    func checkNow() {
        holdsBackWindows = false
        controller?.checkForUpdates(nil)
    }

    // MARK: - SPUUpdaterDelegate

    func updater(_ updater: SPUUpdater, mayPerform updateCheck: SPUUpdateCheck) throws {
        if holdsBackWindows, updateCheck == .updatesInBackground {
            throw CocoaError(.userCancelled)
        }
    }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        defaults.set(item.displayVersionString, forKey: Self.pendingVersionKey)
        onFoundUpdate?(item.displayVersionString)
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: any Error) {
        defaults.removeObject(forKey: Self.pendingVersionKey)
    }

    func updater(_ updater: SPUUpdater, didFinishUpdateCycleFor updateCheck: SPUUpdateCheck, error: (any Error)?) {
        guard updateCheck == .updateInformation else { return }
        // 調べ終えたときだけ日時を残す。つながらなかったときは残さず、次に開いたときにもう一度調べる。
        // （「新しいバージョンは無い」も Sparkle はエラーとして知らせる。その番号が 1001）
        let nsError = error as NSError?
        if nsError == nil || (nsError?.domain == SUSparkleErrorDomain && nsError?.code == 1001) {
            defaults.set(Date(), forKey: Self.probeDateKey)
        }
    }

    func updater(
        _ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
        immediateInstallationBlock immediateInstallHandler: @escaping () -> Void
    ) -> Bool {
        guard installsNow else { return false }
        immediateInstallHandler()
        return true
    }
}

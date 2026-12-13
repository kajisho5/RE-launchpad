import AppKit
import Observation
import PadCore

/// ひらく画面に並べる物。分類（フォルダ）か、アプリ1つ。
enum LauncherEntry: Identifiable, Equatable {
    case group(ShelfGroup)
    case item(ShelfItem)

    var id: String {
        switch self {
        case .group(let group): "group:" + group.id
        case .item(let item): "item:" + item.id
        }
    }
}

/// ひらく画面の場面。
enum LauncherStage: Equatable {
    case loading
    case ready
    case empty
    case unreadable(String)
}

/// 前回からの変わり（知らせの帯に出す数）。
struct LauncherNotice: Equatable {
    var added: Int
    var removed: Int
}

@MainActor
@Observable
final class LauncherModel {
    private(set) var stage: LauncherStage = .loading
    private(set) var entries: [LauncherEntry] = []
    private(set) var openGroup: ShelfGroup?
    /// キーで選んでいる位置。フォルダを開いているときは、その中での位置。
    private(set) var selection: Int?
    private(set) var notice: LauncherNotice?
    /// 人に知らせること（アプリが見つからない、開けなかった）。
    private(set) var message: String?
    /// 画面の幅から決まる列の数。矢印キーの上下で使う。
    var columns = 7

    let root: URL
    var onQuit: (() -> Void)?
    var onSetup: (() -> Void)?
    var onUpdateApp: (() -> Void)?
    /// 入れられる新しいバージョン（あれば、左下に小さく知らせる）。
    var updateVersion: String?

    private let unsortedName: String
    private let appRoots: [URL]?
    private let launchItem: String?
    @ObservationIgnored private var icons: [String: NSImage] = [:]
    @ObservationIgnored private var isOpening = false

    /// フォルダを開いたときの列の数。
    static let groupColumnLimit = 5

    init(root: URL, unsortedName: String, appRoots: [URL]?, launchItem: String?) {
        self.root = root
        self.unsortedName = unsortedName
        self.appRoots = appRoots
        self.launchItem = launchItem
    }

    // MARK: - 読む

    func load() {
        let root = root
        let unsortedName = unsortedName
        let appRoots = appRoots
        Task {
            let result = await Task.detached { () -> Result<Shelf, ShelfError> in
                do {
                    return .success(try ShelfReader.read(root: root, unsortedName: unsortedName))
                } catch let error as ShelfError {
                    return .failure(error)
                } catch {
                    return .failure(.unreadable(error.localizedDescription))
                }
            }.value
            switch result {
            case .success(let shelf):
                entries = shelf.groups.map(LauncherEntry.group) + shelf.loose.map(LauncherEntry.item)
                stage = shelf.isEmpty ? .empty : .ready
                pressLaunchItemIfAsked(in: shelf)
            case .failure(.unreadable(let reason)):
                stage = .unreadable(reason)
            }

            // 変わりを調べるのは、並べ終えてから。分かったときだけ帯を出す。
            let plan = await Task.detached { () -> UpdatePlan? in
                guard let manifest = try? Manifest.load(from: root) else { return nil }
                return UpdatePlanner.plan(
                    root: root, manifest: manifest, installed: Worker.installedApps(roots: appRoots),
                    unsortedName: unsortedName
                )
            }.value
            if let plan, !plan.isEmpty {
                notice = LauncherNotice(added: plan.additions.count, removed: plan.removals.count)
            }
        }
    }

    private func pressLaunchItemIfAsked(in shelf: Shelf) {
        guard let launchItem else { return }
        let all = shelf.loose + shelf.groups.flatMap(\.items)
        if let item = all.first(where: { $0.name == launchItem }) {
            press(item)
        } else {
            message = L("launcher.missing", launchItem)
        }
    }

    func icon(for app: URL) -> NSImage {
        if let cached = icons[app.path] { return cached }
        let image = NSWorkspace.shared.icon(forFile: app.path)
        icons[app.path] = image
        return image
    }

    // MARK: - 操作

    /// いま矢印キーで動ける範囲の個数と列の数。
    private var field: (count: Int, columns: Int) {
        if let openGroup {
            return (openGroup.items.count, min(openGroup.items.count, Self.groupColumnLimit))
        }
        return (entries.count, max(columns, 1))
    }

    func press(_ entry: LauncherEntry) {
        switch entry {
        case .group(let group): open(group)
        case .item(let item): press(item)
        }
    }

    func open(_ group: ShelfGroup) {
        message = nil
        selection = nil
        openGroup = group
    }

    func closeGroup() {
        guard let group = openGroup else { return }
        openGroup = nil
        message = nil
        selection = entries.firstIndex(of: .group(group))
    }

    func press(_ item: ShelfItem) {
        guard !isOpening else { return }
        guard let app = item.appURL else {
            message = L("launcher.missing", item.name)
            return
        }
        isOpening = true
        message = nil
        NSWorkspace.shared.openApplication(at: app, configuration: NSWorkspace.OpenConfiguration()) { [weak self] _, error in
            let reason = error?.localizedDescription
            Task { @MainActor in
                guard let self else { return }
                self.isOpening = false
                if let reason {
                    // 開けなかったときは、画面を閉じずに理由を出す
                    self.message = L("launcher.openFailed", item.name, reason)
                } else {
                    self.onQuit?()
                }
            }
        }
    }

    /// 何もない所を押した、または Esc。フォルダを開いていれば閉じ、そうでなければ終わる。
    func cancel() {
        if openGroup != nil {
            closeGroup()
        } else {
            onQuit?()
        }
    }

    func setup() {
        onSetup?()
    }

    func updateApp() {
        onUpdateApp?()
    }

    func revealRoot() {
        NSWorkspace.shared.activateFileViewerSelecting([root])
        onQuit?()
    }

    /// キーを処理する。処理したら true。
    func handleKey(_ code: UInt16) -> Bool {
        switch code {
        case KeyCode.escape:
            cancel()
        case KeyCode.left:
            move(by: -1)
        case KeyCode.right:
            move(by: 1)
        case KeyCode.up:
            move(by: -field.columns)
        case KeyCode.down:
            move(by: field.columns)
        case KeyCode.returnKey, KeyCode.enter:
            activateSelection()
        default:
            return false
        }
        return true
    }

    private func move(by step: Int) {
        let field = field
        guard field.count > 0 else { return }
        guard let current = selection else {
            selection = 0
            return
        }
        let next = current + step
        if next >= 0, next < field.count {
            selection = next
        } else if step > 1, current / field.columns < (field.count - 1) / field.columns {
            // 下の段が短いときは、その段の最後へ
            selection = field.count - 1
        }
    }

    private func activateSelection() {
        guard let selection else { return }
        if let openGroup {
            if openGroup.items.indices.contains(selection) { press(openGroup.items[selection]) }
        } else if entries.indices.contains(selection) {
            press(entries[selection])
        }
    }
}

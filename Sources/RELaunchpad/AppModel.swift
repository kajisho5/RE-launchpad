import AppKit
import Observation
import PadCore

/// 記録が使えない理由。
enum RecordProblem: Sendable, Equatable {
    case notFound
    case unreadable(String)
    case unexpected(String)
    case empty
}

/// 画面の場面。
enum Stage: Sendable {
    case searching
    case noRecord(RecordProblem)
    case review(ExportPlan)
    case update(UpdatePlan, Manifest)
    case working
    case exported(ExportResult)
    case updated(UpdateResult)
    case failed(title: String, detail: String, root: URL?)
}

/// 時間のかかる仕事（ファイルの読み書き）。画面とは別の所で動かす。
enum Worker {
    static func installedApps(roots: [URL]?) -> [InstalledApp] {
        DirectoryAppScanner(roots: roots ?? DirectoryAppScanner.standardRoots).installedApps()
    }

    static func readRecord(at url: URL?) -> Result<PadRecord, RecordError> {
        guard let url else { return .failure(.notFound) }
        do {
            return .success(try RecordReader.read(from: url))
        } catch let error as RecordError {
            return .failure(error)
        } catch {
            return .failure(.unreadable(error.localizedDescription))
        }
    }
}

@MainActor
@Observable
final class AppModel {
    private(set) var stage: Stage = .searching
    private(set) var root: URL
    private var record: PadRecord?
    private let options: LaunchOptions
    private let defaults: UserDefaults

    let unsortedName = L("folder.unsorted")

    init(options: LaunchOptions = .current(), defaults: UserDefaults = .standard) {
        self.options = options
        self.defaults = defaults
        self.root = options.rootURL
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(L("folder.root"), isDirectory: true)
    }

    var appearance: String? { options.appearance }
    var skipsUpdateCheck: Bool { options.skipsUpdateCheck }
    var installsUpdateNow: Bool { options.installsUpdateNow }

    /// 起動したとき、ひらく画面を出すかどうか。分類フォルダがもうあるときだけ出す。
    var opensLauncher: Bool {
        !options.opensSetup && !options.runsAutomatically && Manifest.exists(in: root)
    }

    func makeLauncherModel() -> LauncherModel {
        LauncherModel(root: root, unsortedName: unsortedName, appRoots: options.appRoots, launchItem: options.launchItem)
    }

    /// 書き出し先を、利用者に分かる言い方にする（ホームからの道順）。
    var rootDisplay: String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let path = root.path
        let parts: [String]
        if path == home || path.hasPrefix(home + "/") {
            parts = [L("path.home")] + path.dropFirst(home.count).split(separator: "/").map(String.init)
        } else {
            parts = path.split(separator: "/").map(String.init)
        }
        return parts.joined(separator: " › ")
    }

    // MARK: - 始める

    func start() {
        stage = .searching
        if Manifest.exists(in: root) {
            loadUpdate()
        } else {
            loadRecord(from: options.recordURL ?? RecordLocator.defaultRecordURL())
        }
    }

    private func loadRecord(from url: URL?) {
        stage = .searching
        Task {
            let result = await Task.detached { Worker.readRecord(at: url) }.value
            switch result {
            case .success(let record):
                if record.folders.isEmpty {
                    stage = .noRecord(.empty)
                } else {
                    self.record = record
                    await replan()
                }
            case .failure(.notFound):
                stage = .noRecord(.notFound)
            case .failure(.unreadable(let reason)):
                stage = .noRecord(.unreadable(reason))
            case .failure(.unexpectedSchema(let reason)):
                stage = .noRecord(.unexpected(reason))
            }
        }
    }

    private func replan() async {
        guard let record else { return }
        let root = root
        let roots = options.appRoots
        let unsortedName = unsortedName
        let plan = await Task.detached {
            ExportPlanner.plan(
                record: record, installed: Worker.installedApps(roots: roots), root: root, unsortedName: unsortedName
            )
        }.value
        stage = .review(plan)
        if options.runsAutomatically, plan.canExport { export(plan) }
    }

    private func loadUpdate() {
        let root = root
        let roots = options.appRoots
        let unsortedName = unsortedName
        Task {
            let outcome = await Task.detached { () -> Result<(UpdatePlan, Manifest), ManifestError> in
                do {
                    guard let manifest = try Manifest.load(from: root) else {
                        return .failure(.corrupt("missing"))
                    }
                    let plan = UpdatePlanner.plan(
                        root: root, manifest: manifest, installed: Worker.installedApps(roots: roots),
                        unsortedName: unsortedName
                    )
                    return .success((plan, manifest))
                } catch let error as ManifestError {
                    return .failure(error)
                } catch {
                    return .failure(.corrupt(error.localizedDescription))
                }
            }.value
            switch outcome {
            case .success(let (plan, manifest)):
                stage = .update(plan, manifest)
                if options.runsAutomatically, !plan.isEmpty { update(plan, manifest: manifest) }
            case .failure(.corrupt(let reason)):
                stage = .failed(title: L("error.manifest.title"), detail: L("error.manifest.detail", reason), root: root)
            }
        }
    }

    // MARK: - 利用者の操作

    /// 記録のファイルを選んでもらう（Time Machine から戻したファイルなど）。
    func chooseRecord() {
        let panel = NSOpenPanel()
        panel.message = L("panel.record.message")
        panel.prompt = L("panel.record.prompt")
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        panel.treatsFilePackagesAsDirectories = true
        if let usual = RecordLocator.defaultRecordURL()?.deletingLastPathComponent(),
           FileManager.default.fileExists(atPath: usual.path) {
            panel.directoryURL = usual
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        loadRecord(from: url)
    }

    /// 書き出し先（分類フォルダを置く場所）を選んでもらう。
    func chooseDestination() {
        let panel = NSOpenPanel()
        panel.message = L("panel.destination.message", root.lastPathComponent)
        panel.prompt = L("panel.destination.prompt")
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = root.deletingLastPathComponent()
        guard panel.runModal() == .OK, let parent = panel.url else { return }
        root = parent.appendingPathComponent(root.lastPathComponent, isDirectory: true)
        if Manifest.exists(in: root) {
            defaults.set(root.path, forKey: LaunchOptions.rootKey)
            stage = .searching
            loadUpdate()
        } else {
            Task { await replan() }
        }
    }

    func export(_ plan: ExportPlan) {
        stage = .working
        Task {
            let outcome = await Task.detached { () -> Result<ExportResult, ExportError> in
                do {
                    return .success(try Exporter.run(plan))
                } catch let error as ExportError {
                    return .failure(error)
                } catch {
                    return .failure(.failed(aliasesCreated: 0, path: plan.root.path, reason: error.localizedDescription))
                }
            }.value
            switch outcome {
            case .success(let result):
                defaults.set(result.root.path, forKey: LaunchOptions.rootKey)
                stage = .exported(result)
            case .failure(.blocked), .failure(.nothingToExport):
                // 計画のあとで書き出し先の様子が変わった。計画を作り直して見せる。
                await replan()
            case .failure(.failed(let created, let path, let reason)):
                stage = .failed(
                    title: L("error.export.title"),
                    detail: L("error.export.detail", created, path, reason),
                    root: created > 0 ? plan.root : nil
                )
            }
        }
    }

    func update(_ plan: UpdatePlan, manifest: Manifest) {
        stage = .working
        Task {
            let outcome = await Task.detached { () -> Result<UpdateResult, UpdateError> in
                do {
                    return .success(try Updater.run(plan, manifest: manifest))
                } catch let error as UpdateError {
                    return .failure(error)
                } catch {
                    return .failure(.failed(added: 0, removed: 0, path: plan.root.path, reason: error.localizedDescription))
                }
            }.value
            switch outcome {
            case .success(let result):
                stage = .updated(result)
            case .failure(.failed(let added, let removed, let path, let reason)):
                stage = .failed(
                    title: L("error.update.title"),
                    detail: L("error.update.detail", added, removed, path, reason),
                    root: plan.root
                )
            }
        }
    }

    func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
}

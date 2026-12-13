import Foundation
import Testing
@testable import PadCore

@Suite("開き直して更新する")
struct UpdateTests {
    static let unsorted = "未分類"

    struct Scene {
        let workspace: Workspace
        let apps: URL
        let root: URL
        var installed: [InstalledApp]
    }

    /// 1回書き出した直後の状態を作る。
    func exported() throws -> Scene {
        let workspace = try Workspace()
        let apps = try workspace.folder("Apps")
        let installed = [
            try Fixture.app("ソラノート", id: "soranote", in: apps),
            try Fixture.app("ネイロ箱", id: "neirobako", in: apps),
            try Fixture.app("ヒトヤスミ", id: "hitoyasumi", in: apps),
        ]
        let record = PadRecord(
            folders: [
                RecordFolder(title: "しごと道具", apps: [RecordApp(title: "ソラノート", bundleID: "test.kakuu.soranote")]),
                RecordFolder(title: "音あそび", apps: [RecordApp(title: "ネイロ箱", bundleID: "test.kakuu.neirobako")]),
            ],
            looseApps: []
        )
        let root = workspace.url.appendingPathComponent("分類")
        _ = try Exporter.run(ExportPlanner.plan(
            record: record, installed: installed, root: root, unsortedName: Self.unsorted
        ))
        return Scene(workspace: workspace, apps: apps, root: root, installed: installed)
    }

    func makePlan(_ scene: Scene) throws -> (UpdatePlan, Manifest) {
        let manifest = try #require(try Manifest.load(from: scene.root))
        let plan = UpdatePlanner.plan(
            root: scene.root, manifest: manifest, installed: scene.installed, unsortedName: Self.unsorted
        )
        return (plan, manifest)
    }

    @Test("変わりが無ければ、することも無い")
    func nothingToDo() throws {
        let scene = try exported()
        let (plan, _) = try makePlan(scene)
        #expect(plan.isEmpty)
    }

    @Test("新しく入れたアプリは「未分類」に足す。2回目はもう足さない")
    func addsNewApps() throws {
        var scene = try exported()
        scene.installed.append(try Fixture.app("シンイリ", id: "shin-iri", in: scene.apps))

        let (plan, manifest) = try makePlan(scene)
        #expect(plan.additions.map(\.name) == ["シンイリ"])
        #expect(plan.removals.isEmpty)

        let result = try Updater.run(plan, manifest: manifest)
        #expect(result.added == 1)
        let unsorted = scene.root.appendingPathComponent("未分類")
        #expect(Fixture.fileNames(in: unsorted).contains { $0.hasPrefix("シンイリ") })
        #expect(Fixture.fileNames(in: unsorted).contains { $0.hasPrefix("ヒトヤスミ") }, "前からあった物はそのまま")

        let (again, _) = try makePlan(scene)
        #expect(again.isEmpty)
    }

    @Test("利用者が自分で消したエイリアスは、勝手に戻さない")
    func respectsUserDeletion() throws {
        let scene = try exported()
        let unsorted = scene.root.appendingPathComponent("未分類")
        for name in Fixture.fileNames(in: unsorted) {
            try FileManager.default.removeItem(at: unsorted.appendingPathComponent(name))
        }
        let (plan, _) = try makePlan(scene)
        #expect(plan.isEmpty)
    }

    @Test("消えたアプリのエイリアスだけを片付ける。ほかのファイルには触らない")
    func removesStaleAliases() throws {
        var scene = try exported()
        let folder = scene.root.appendingPathComponent("音あそび")
        let note = folder.appendingPathComponent("メモ.txt")
        try Data("自分で置いたメモ".utf8).write(to: note)
        // アプリではない物を指すエイリアスは、指す先が消えても対象外
        let document = scene.workspace.url.appendingPathComponent("書類.txt")
        try Data("x".utf8).write(to: document)
        let documentAlias = try AliasWriter.write(target: document, at: folder.appendingPathComponent("書類のエイリアス"))
        try FileManager.default.removeItem(at: document)

        let gone = scene.installed.remove(at: 1)
        try FileManager.default.removeItem(at: gone.url)

        let (plan, manifest) = try makePlan(scene)
        #expect(plan.additions.isEmpty)
        #expect(plan.removals.map(\.folderName) == ["音あそび"])
        #expect(plan.removals.first?.name == "ネイロ箱")

        let result = try Updater.run(plan, manifest: manifest)
        #expect(result.removed == 1)
        #expect(Fixture.fileNames(in: folder) == [documentAlias.lastPathComponent, "メモ.txt"].sorted())
        #expect(Fixture.fileNames(in: scene.root.appendingPathComponent("しごと道具")).count == 1)
    }

    @Test("Finder で別のフォルダに動かしたエイリアスも、消えたら片付ける。動かしただけなら残す")
    func followsMovedAliases() throws {
        var scene = try exported()
        let custom = try scene.workspace.folder("分類/自分で作った棚")
        for folderName in ["しごと道具", "音あそび"] {
            let folder = scene.root.appendingPathComponent(folderName)
            for name in Fixture.fileNames(in: folder) {
                try FileManager.default.moveItem(
                    at: folder.appendingPathComponent(name), to: custom.appendingPathComponent(name)
                )
            }
        }
        let (unchanged, _) = try makePlan(scene)
        #expect(unchanged.isEmpty, "動かしただけでは何も起きない")

        let gone = scene.installed.remove(at: 1)
        try FileManager.default.removeItem(at: gone.url)
        let (plan, _) = try makePlan(scene)
        #expect(plan.removals.map(\.folderName) == ["自分で作った棚"])
    }

    @Test("アプリを別の場所に動かしただけなら、片付けない")
    func keepsAliasOfMovedApp() throws {
        var scene = try exported()
        let elsewhere = try scene.workspace.folder("べつの置き場")
        let moved = elsewhere.appendingPathComponent("ネイロ箱.app")
        try FileManager.default.moveItem(at: scene.installed[1].url, to: moved)
        scene.installed[1] = InstalledApp(name: "ネイロ箱", bundleID: scene.installed[1].bundleID, url: moved)

        let (plan, _) = try makePlan(scene)
        #expect(plan.isEmpty)
    }

    @Test("消えたアプリを入れ直すと、また「未分類」に足す")
    func addsBackReinstalledApp() throws {
        var scene = try exported()
        let gone = scene.installed.remove(at: 1)
        try FileManager.default.removeItem(at: gone.url)
        let (cleanup, manifest) = try makePlan(scene)
        #expect(cleanup.removals.count == 1)
        _ = try Updater.run(cleanup, manifest: manifest)

        scene.installed.append(try Fixture.app("ネイロ箱", id: "neirobako", in: scene.apps))
        let (plan, _) = try makePlan(scene)
        #expect(plan.additions.map(\.name) == ["ネイロ箱"])
    }

    @Test("記録に載っていて入っていなかったアプリも、あとで入れたら「未分類」に足す")
    func addsAppThatWasMissingAtExport() throws {
        let workspace = try Workspace()
        let apps = try workspace.folder("Apps")
        var installed = [try Fixture.app("ソラノート", id: "soranote", in: apps)]
        let record = PadRecord(
            folders: [RecordFolder(title: "しごと道具", apps: [
                RecordApp(title: "ソラノート", bundleID: "test.kakuu.soranote"),
                RecordApp(title: "センビキ", bundleID: "test.kakuu.senbiki"),
            ])],
            looseApps: []
        )
        let root = workspace.url.appendingPathComponent("分類")
        _ = try Exporter.run(ExportPlanner.plan(
            record: record, installed: installed, root: root, unsortedName: Self.unsorted
        ))

        installed.append(try Fixture.app("センビキ", id: "senbiki", in: apps))
        let (plan, _) = try makePlan(Scene(workspace: workspace, apps: apps, root: root, installed: installed))
        #expect(plan.additions.map(\.name) == ["センビキ"])
    }

    @Test("目印の一覧から外れていても、エイリアスがもうあるアプリは二重に足さない")
    func neverAddsTwice() throws {
        let scene = try exported()
        var manifest = try #require(try Manifest.load(from: scene.root))
        manifest.seen = []
        try manifest.save(to: scene.root)

        let (plan, _) = try makePlan(scene)
        #expect(plan.isEmpty)
        #expect(plan.seen.count == 3)
    }

    @Test("アプリが1つも見つからないときは、目印の一覧をそのまま残す")
    func keepsSeenWhenScanFindsNothing() throws {
        var scene = try exported()
        scene.installed = []
        let (plan, manifest) = try makePlan(scene)
        #expect(plan.additions.isEmpty)
        #expect(plan.seen == manifest.seen)
    }

    @Test("片付けるかどうかの決まり")
    func staleRule() {
        let none: (String) -> Bool = { _ in false }
        #expect(StaleRule.isStale(originalPath: "/Applications/キエタ.app", exists: none, resolves: { false }))
        #expect(!StaleRule.isStale(originalPath: nil, exists: none, resolves: { false }), "指す先が読めない")
        #expect(!StaleRule.isStale(originalPath: "/Users/x/書類.txt", exists: none, resolves: { false }), "アプリではない")
        #expect(!StaleRule.isStale(originalPath: "/Applications/アル.app", exists: { _ in true }, resolves: { false }))
        #expect(!StaleRule.isStale(originalPath: "/Applications/ウゴイタ.app", exists: none, resolves: { true }))
        #expect(
            !StaleRule.isStale(originalPath: "/Volumes/ソトヅケ/アプリ.app", exists: none, resolves: { false }),
            "外付けディスクがつながっていないだけ"
        )
        #expect(
            StaleRule.isStale(
                originalPath: "/Volumes/ソトヅケ/アプリ.app", exists: { $0 == "/Volumes/ソトヅケ" }, resolves: { false }
            ),
            "ディスクはつながっているのに、アプリが無い"
        )
    }

    @Test("目印が壊れていたら、そう分かる。無ければ nil")
    func manifestProblems() throws {
        let workspace = try Workspace()
        let root = try workspace.folder("分類")
        #expect(try Manifest.load(from: root) == nil)
        try Data("{ こわれた".utf8).write(to: Manifest.url(in: root))
        do {
            _ = try Manifest.load(from: root)
            Issue.record("壊れた目印が読めてしまった")
        } catch let error as ManifestError {
            guard case .corrupt = error else {
                Issue.record("想定外のエラー: \(error)")
                return
            }
        }
    }
}

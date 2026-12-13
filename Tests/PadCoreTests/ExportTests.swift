import Foundation
import Testing
@testable import PadCore

@Suite("書き出す")
struct ExportTests {
    static let unsorted = "未分類"

    /// 記録（架空）と、入っているアプリ（センビキとハクシュは消えている。アトカラは後から入れた）。
    func scene(in workspace: Workspace) throws -> (record: PadRecord, installed: [InstalledApp]) {
        let apps = try workspace.folder("Apps")
        let record = PadRecord(
            folders: [
                RecordFolder(title: "しごと道具", apps: [
                    RecordApp(title: "ソラノート", bundleID: "test.kakuu.soranote"),
                    RecordApp(title: "ハネペン", bundleID: "test.kakuu.hanepen"),
                ]),
                RecordFolder(title: "おえかき", apps: [
                    RecordApp(title: "イロミズ", bundleID: "test.kakuu.iromizu"),
                    RecordApp(title: "センビキ", bundleID: "test.kakuu.senbiki"),
                ]),
            ],
            looseApps: [RecordApp(title: "ヒトヤスミ", bundleID: "test.kakuu.hitoyasumi")]
        )
        let installed = [
            try Fixture.app("ソラノート", id: "soranote", in: apps),
            try Fixture.app("ハネペン", id: "hanepen", in: apps),
            try Fixture.app("イロミズ", id: "iromizu", in: apps),
            try Fixture.app("ヒトヤスミ", id: "hitoyasumi", in: apps),
            try Fixture.app("アトカラ", id: "atokara", in: apps),
        ]
        return (record, installed)
    }

    @Test("計画：消えたアプリは「作らない」、フォルダに無いアプリは「未分類」へ")
    func plansFoldersAndUnsorted() throws {
        let workspace = try Workspace()
        let (record, installed) = try scene(in: workspace)
        let root = workspace.url.appendingPathComponent("分類")

        let plan = ExportPlanner.plan(record: record, installed: installed, root: root, unsortedName: Self.unsorted)

        #expect(plan.folders.map(\.name) == ["しごと道具", "おえかき", "未分類"])
        #expect(plan.folders[1].items.map { $0.target == nil } == [false, true])
        #expect(plan.folders[2].isUnsorted)
        #expect(plan.folders[2].items.map(\.name) == ["アトカラ", "ヒトヤスミ"])
        #expect(plan.aliasCount == 5)
        #expect(plan.missingCount == 1)
        #expect(plan.problem == nil)
        #expect(plan.canExport)
        #expect(!plan.seen.contains("test.kakuu.senbiki"), "入っていないアプリは「見たアプリ」に入れない")
        #expect(plan.seen.contains("test.kakuu.atokara"))
        #expect(!FileManager.default.fileExists(atPath: root.path), "計画を作るだけでは何も作らない")
    }

    @Test("計画：使えない文字は置き換え、同じ名前は番号を付け、同じ名前のフォルダはまとめる")
    func plansNames() throws {
        let workspace = try Workspace()
        let apps = try workspace.folder("Apps")
        let installed = [
            try Fixture.app("ナマエA", id: "a", in: apps),
            try Fixture.app("ナマエB", id: "b", in: apps),
            try Fixture.app("ナマエC", id: "c", in: apps),
        ]
        let record = PadRecord(
            folders: [
                RecordFolder(title: "仕事/家: メモ", apps: [
                    RecordApp(title: "オナジ", bundleID: "test.kakuu.a"),
                    RecordApp(title: "オナジ", bundleID: "test.kakuu.b"),
                ]),
                RecordFolder(title: "仕事/家: メモ", apps: [RecordApp(title: "ベツ", bundleID: "test.kakuu.c")]),
            ],
            looseApps: []
        )
        let plan = ExportPlanner.plan(
            record: record, installed: installed, root: workspace.url.appendingPathComponent("分類"),
            unsortedName: Self.unsorted
        )
        #expect(plan.folders.map(\.name) == ["仕事-家- メモ"])
        #expect(plan.folders[0].items.map(\.name) == ["オナジ", "オナジ 2", "ベツ"])
    }

    @Test("実行：フォルダとエイリアスができ、エイリアスは正しいアプリを指す")
    func exportsAliases() throws {
        let workspace = try Workspace()
        let (record, installed) = try scene(in: workspace)
        let root = workspace.url.appendingPathComponent("分類")
        let plan = ExportPlanner.plan(record: record, installed: installed, root: root, unsortedName: Self.unsorted)

        let result = try Exporter.run(plan)

        #expect(result.foldersCreated == 3)
        #expect(result.aliasesCreated == 5)
        #expect(Fixture.fileNames(in: root) == ["おえかき", "しごと道具", "未分類"])
        #expect(Fixture.fileNames(in: root.appendingPathComponent("おえかき")).count == 1, "消えたアプリの分は作らない")

        let byID = Dictionary(uniqueKeysWithValues: installed.map { ($0.bundleID, $0) })
        for folder in plan.folders {
            let folderURL = root.appendingPathComponent(folder.name)
            let created = Fixture.fileNames(in: folderURL)
            #expect(created.count == folder.aliasCount)
            for item in folder.items where item.target != nil {
                let name = try #require(created.first { $0 == item.name || $0 == item.name + ".alias" }, "\(item.name) が無い")
                let alias = folderURL.appendingPathComponent(name)
                #expect(AliasWriter.isAlias(alias), "\(name) は Finder のエイリアスのはず")
                let target = try AliasWriter.resolve(alias).resolvingSymlinksInPath()
                #expect(target.path == byID[item.bundleID]?.url.resolvingSymlinksInPath().path)
            }
        }

        let manifest = try #require(try Manifest.load(from: root))
        #expect(manifest.seen == plan.seen)
        // アプリ本体には触っていない
        for app in installed {
            #expect(Fixture.fileNames(in: app.url.appendingPathComponent("Contents")) == ["Info.plist"])
        }
    }

    @Test("同じ名前のフォルダがあれば、何も作らずに止まる")
    func refusesToOverwrite() throws {
        let workspace = try Workspace()
        let (record, installed) = try scene(in: workspace)
        let root = try workspace.folder("分類")
        let mine = try workspace.folder("分類/おえかき")
        try Data("大事なメモ".utf8).write(to: mine.appendingPathComponent("メモ.txt"))

        let plan = ExportPlanner.plan(record: record, installed: installed, root: root, unsortedName: Self.unsorted)
        #expect(plan.problem == .existingFolders(["おえかき"]))
        #expect(plan.folders.map(\.conflicts) == [false, true, false])
        #expect(!plan.canExport)

        #expect(throws: ExportError.blocked(.existingFolders(["おえかき"]))) { try Exporter.run(plan) }
        #expect(Fixture.fileNames(in: root) == ["おえかき"], "ほかのフォルダも作っていない")
        #expect(Fixture.fileNames(in: mine) == ["メモ.txt"])
        #expect(!Manifest.exists(in: root))
    }

    @Test("計画のあとに同じ名前のフォルダができても、上書きしない")
    func recheckBeforeWriting() throws {
        let workspace = try Workspace()
        let (record, installed) = try scene(in: workspace)
        let root = workspace.url.appendingPathComponent("分類")
        let plan = ExportPlanner.plan(record: record, installed: installed, root: root, unsortedName: Self.unsorted)
        #expect(plan.canExport)

        _ = try workspace.folder("分類/しごと道具")
        #expect(throws: ExportError.blocked(.existingFolders(["しごと道具"]))) { try Exporter.run(plan) }
        #expect(Fixture.fileNames(in: root) == ["しごと道具"])
    }

    @Test("書き出し先の名前でファイルがあれば止まる")
    func refusesFileAtRoot() throws {
        let workspace = try Workspace()
        let (record, installed) = try scene(in: workspace)
        let root = workspace.url.appendingPathComponent("分類")
        try Data("x".utf8).write(to: root)
        let plan = ExportPlanner.plan(record: record, installed: installed, root: root, unsortedName: Self.unsorted)
        #expect(plan.problem == .notADirectory)
        #expect(throws: ExportError.blocked(.notADirectory)) { try Exporter.run(plan) }
    }

    @Test("アプリ置き場から、入っているアプリを集められる（中のフォルダも見る。.app の中は見ない）")
    func scansApplications() throws {
        let workspace = try Workspace()
        let apps = try workspace.folder("Apps")
        try Fixture.app("オモテ", id: "omote", in: apps)
        try Fixture.app("オク", id: "oku", in: try workspace.folder("Apps/道具箱"))
        let outer = try Fixture.app("イレコ", id: "ireko", in: apps)
        try Fixture.app("ナカミ", id: "nakami", in: outer.url.appendingPathComponent("Contents"))
        try FileManager.default.createDirectory(
            at: apps.appendingPathComponent("カラ.app/Contents"), withIntermediateDirectories: true
        )

        let found = DirectoryAppScanner(roots: [apps, workspace.url.appendingPathComponent("無い置き場")]).installedApps()
        #expect(Set(found.map(\.bundleID)) == ["test.kakuu.omote", "test.kakuu.oku", "test.kakuu.ireko"])
        #expect(found.first { $0.bundleID == "test.kakuu.oku" }?.name == "オク")
    }
}

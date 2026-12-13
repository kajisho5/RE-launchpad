import Foundation
import Testing
@testable import PadCore

@Suite("分類フォルダを読む（ひらく画面）")
struct ShelfReaderTests {
    static let unsorted = "未分類"

    struct Scene {
        let workspace: Workspace
        let apps: URL
        let root: URL
    }

    /// 架空のアプリを置き、分類フォルダを手で組み立てる。
    func scene() throws -> Scene {
        let workspace = try Workspace()
        let apps = try workspace.folder("Apps")
        let root = try workspace.folder("分類")
        return Scene(workspace: workspace, apps: apps, root: root)
    }

    @discardableResult
    func alias(_ name: String, id: String, in folder: URL, scene: Scene) throws -> URL {
        let app = try Fixture.app(name, id: id, in: scene.apps)
        return try AliasWriter.write(target: app.url, at: folder.appendingPathComponent(name))
    }

    func folder(_ name: String, in scene: Scene) throws -> URL {
        let url = scene.root.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test("フォルダは分類に、未分類の中身はそのまま並ぶ。どちらも名前順")
    func readsGroupsAndLoose() throws {
        let scene = try scene()
        let work = try folder("しごと道具", in: scene)
        try alias("ハネペン", id: "hanepen", in: work, scene: scene)
        try alias("カゾエ表", id: "kazoehyo", in: work, scene: scene)
        let sound = try folder("音あそび", in: scene)
        try alias("ネイロ箱", id: "neirobako", in: sound, scene: scene)
        let unsorted = try folder(Self.unsorted, in: scene)
        try alias("トケイ草", id: "tokeiso", in: unsorted, scene: scene)
        try alias("アサヤケ地図", id: "asayake", in: unsorted, scene: scene)

        let shelf = try ShelfReader.read(root: scene.root, unsortedName: Self.unsorted)

        #expect(shelf.groups.map(\.name) == ["しごと道具", "音あそび"].sorted {
            $0.localizedStandardCompare($1) == .orderedAscending
        })
        let workGroup = try #require(shelf.groups.first { $0.name == "しごと道具" })
        #expect(workGroup.items.map(\.name) == ["カゾエ表", "ハネペン"])
        #expect(shelf.loose.map(\.name) == ["アサヤケ地図", "トケイ草"])
        #expect(shelf.loose.allSatisfy { $0.appURL != nil })
        let target = try #require(workGroup.items.first?.appURL)
        #expect(target.resolvingSymlinksInPath().lastPathComponent == "カゾエ表.app")
    }

    @Test("指す先のアプリが無くなったエイリアスは、名前だけ残して「無い」と分かる")
    func marksMissingApps() throws {
        let scene = try scene()
        let draw = try folder("おえかき", in: scene)
        try alias("イロミズ", id: "iromizu", in: draw, scene: scene)
        try alias("センビキ", id: "senbiki", in: draw, scene: scene)
        try FileManager.default.removeItem(at: scene.apps.appendingPathComponent("センビキ.app"))

        let shelf = try ShelfReader.read(root: scene.root, unsortedName: Self.unsorted)

        let group = try #require(shelf.groups.first)
        #expect(group.items.map(\.name) == ["イロミズ", "センビキ"])
        #expect(group.items.map { $0.appURL == nil } == [false, true])
        #expect(group.missingCount == 1)
    }

    @Test("エイリアスでない物、目印のファイル、空のフォルダ、2段目のフォルダは並べない")
    func ignoresOtherFiles() throws {
        let scene = try scene()
        try Manifest(seen: []).save(to: scene.root)
        let work = try folder("しごと道具", in: scene)
        try alias("ソラノート", id: "soranote", in: work, scene: scene)
        try Data("メモ".utf8).write(to: work.appendingPathComponent("メモ.txt"))
        try Data("メモ".utf8).write(to: scene.root.appendingPathComponent("よみもの.txt"))
        _ = try folder("からっぽ", in: scene)
        let nested = work.appendingPathComponent("奥", isDirectory: true)
        try FileManager.default.createDirectory(at: nested, withIntermediateDirectories: true)
        try alias("オクノ箱", id: "okunohako", in: nested, scene: scene)

        let shelf = try ShelfReader.read(root: scene.root, unsortedName: Self.unsorted)

        #expect(shelf.groups.map(\.name) == ["しごと道具"])
        #expect(shelf.groups.first?.items.map(\.name) == ["ソラノート"])
        #expect(shelf.loose.isEmpty)
    }

    @Test("分類フォルダの直下に置いたエイリアスは、未分類と同じ扱いで並ぶ")
    func readsAliasesAtTheTop() throws {
        let scene = try scene()
        try alias("ミナモ鏡", id: "minamo", in: scene.root, scene: scene)

        let shelf = try ShelfReader.read(root: scene.root, unsortedName: Self.unsorted)

        #expect(shelf.groups.isEmpty)
        #expect(shelf.loose.map(\.name) == ["ミナモ鏡"])
        #expect(!shelf.isEmpty)
    }

    @Test("何も入っていなければ空。フォルダが無ければ「読めない」")
    func emptyAndUnreadable() throws {
        let scene = try scene()
        #expect(try ShelfReader.read(root: scene.root, unsortedName: Self.unsorted).isEmpty)

        let nowhere = scene.workspace.url.appendingPathComponent("どこにもない", isDirectory: true)
        #expect(throws: ShelfError.self) {
            try ShelfReader.read(root: nowhere, unsortedName: Self.unsorted)
        }
    }

    @Test("書き出した直後のフォルダを、そのまま読める")
    func readsWhatExporterMade() throws {
        let workspace = try Workspace()
        let apps = try workspace.folder("Apps")
        let installed = [
            try Fixture.app("ソラノート", id: "soranote", in: apps),
            try Fixture.app("ヒトヤスミ", id: "hitoyasumi", in: apps),
        ]
        let record = PadRecord(
            folders: [RecordFolder(title: "しごと道具", apps: [RecordApp(title: "ソラノート", bundleID: "test.kakuu.soranote")])],
            looseApps: []
        )
        let root = workspace.url.appendingPathComponent("分類")
        _ = try Exporter.run(ExportPlanner.plan(
            record: record, installed: installed, root: root, unsortedName: Self.unsorted
        ))

        let shelf = try ShelfReader.read(root: root, unsortedName: Self.unsorted)

        #expect(shelf.groups.map(\.name) == ["しごと道具"])
        #expect(shelf.groups.first?.items.map(\.name) == ["ソラノート"])
        #expect(shelf.loose.map(\.name) == ["ヒトヤスミ"])
    }
}

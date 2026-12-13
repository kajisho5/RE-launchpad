import Foundation
import Testing
@testable import PadCore

@Suite("記録を読む")
struct RecordReaderTests {
    static let expectedFolders: [(String, [String])] = [
        ("しごと道具", ["ソラノート", "ハネペン", "カゾエ表", "ツヅリ帳", "マドグチ便"]),
        ("おえかき", ["コハク写真室", "イロミズ", "センビキ"]),
        ("音あそび", ["ツキミ録音", "ネイロ箱", "ハクシュ"]),
        ("そのほか", ["トケイ草", "ミズタマ計算機"]),
    ]

    func expectNormalLayout(_ record: PadRecord) {
        #expect(record.folders.map(\.title) == Self.expectedFolders.map(\.0))
        for (folder, expected) in zip(record.folders, Self.expectedFolders) {
            #expect(folder.apps.map(\.title) == expected.1, "フォルダ「\(folder.title)」の並び")
        }
        #expect(record.looseApps.map(\.title) == ["ヒトヤスミ", "カサタテ", "ユウヤケ便り"])
        #expect(record.folders.first?.apps.first?.bundleID == "test.kakuu.soranote")
    }

    @Test("フォルダとアプリを、見えていた順に読める（中のページ分けは1つにまとめる）")
    func readsNormalRecord() throws {
        let workspace = try Workspace()
        let record = try RecordReader.read(from: Fixture.record("normal", in: workspace))
        expectNormalLayout(record)
    }

    @Test("まだ本体に書き込まれていない分（-wal）も読める")
    func readsWriteAheadLog() throws {
        let workspace = try Workspace()
        let record = try RecordReader.read(from: Fixture.record("wal", in: workspace))
        expectNormalLayout(record)
    }

    @Test("読み出し専用のファイル（バックアップから戻した物など）も読める")
    func readsReadOnlyRecord() throws {
        let workspace = try Workspace()
        for kind in ["normal", "wal"] {
            let url = try Fixture.record(kind, in: workspace)
            let folder = url.deletingLastPathComponent()
            for name in Fixture.fileNames(in: folder) {
                try FileManager.default.setAttributes(
                    [.posixPermissions: 0o400], ofItemAtPath: folder.appendingPathComponent(name).path
                )
            }
            expectNormalLayout(try RecordReader.read(from: url))
        }
    }

    @Test("元のファイルを書き換えない。そばに余計なファイルも作らない")
    func leavesOriginalUntouched() throws {
        let workspace = try Workspace()
        for kind in ["normal", "wal"] {
            let url = try Fixture.record(kind, in: workspace)
            let folder = url.deletingLastPathComponent()
            let namesBefore = Fixture.fileNames(in: folder)
            var before: [String: Data] = [:]
            for name in namesBefore { before[name] = try Fixture.digest(of: folder.appendingPathComponent(name)) }

            _ = try RecordReader.read(from: url)

            #expect(Fixture.fileNames(in: folder) == namesBefore)
            for name in namesBefore {
                #expect(try Fixture.digest(of: folder.appendingPathComponent(name)) == before[name], "\(kind)/\(name)")
            }
        }
    }

    @Test("フォルダが1つも無い記録は、空として読める")
    func readsEmptyRecord() throws {
        let workspace = try Workspace()
        let record = try RecordReader.read(from: Fixture.record("empty", in: workspace))
        #expect(record.folders.isEmpty)
        #expect(record.looseApps.count == 3)
    }

    @Test("ファイルが無ければ「無い」と分かる")
    func reportsMissingFile() throws {
        let workspace = try Workspace()
        #expect(throws: RecordError.notFound) {
            try RecordReader.read(from: workspace.url.appendingPathComponent("nowhere/db"))
        }
    }

    @Test("壊れたファイルは「読めない」と分かる")
    func reportsBrokenFile() throws {
        let workspace = try Workspace()
        let url = try Fixture.record("broken", in: workspace)
        do {
            _ = try RecordReader.read(from: url)
            Issue.record("壊れたファイルが読めてしまった")
        } catch let error as RecordError {
            guard case .unreadable = error else {
                Issue.record("想定外のエラー: \(error)")
                return
            }
        }
    }

    @Test("Launchpad の記録ではないデータベースは「形が違う」と分かる")
    func reportsUnexpectedSchema() throws {
        let workspace = try Workspace()
        let url = try Fixture.record("schema", in: workspace)
        do {
            _ = try RecordReader.read(from: url)
            Issue.record("形の違うデータベースが読めてしまった")
        } catch let error as RecordError {
            guard case .unexpectedSchema = error else {
                Issue.record("想定外のエラー: \(error)")
                return
            }
        }
    }

    @Test("親子が輪になっていても止まる")
    func survivesCycles() {
        let items = [
            TreeBuilder.Item(id: 1, parent: 2, ordering: 0),
            TreeBuilder.Item(id: 2, parent: 1, ordering: 0),
            TreeBuilder.Item(id: 3, parent: 2, ordering: 0),
        ]
        let record = TreeBuilder.build(
            items: items,
            apps: [3: RecordApp(title: "グルグル", bundleID: "test.kakuu.guruguru")],
            groupTitles: [2: "輪っか"]
        )
        #expect(record.folders.map(\.title) == ["輪っか"])
    }

    @Test("記録の場所は、利用者ごとのフォルダの下になる")
    func locatesDefaultRecord() throws {
        let url = try #require(RecordLocator.defaultRecordURL())
        #expect(url.path.hasPrefix("/private/var/folders/"))
        #expect(url.path.hasSuffix("/com.apple.dock.launchpad/db/db"))
    }
}

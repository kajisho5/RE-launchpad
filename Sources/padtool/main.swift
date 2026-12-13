import CoreGraphics
import Foundation
import PadCore

// 確認用のコマンド。配布物には入れない。
//   padtool inspect [記録ファイル]   記録を読んで、分類を JSON で出す（場所を省くと、この Mac の記録を探す）
//   padtool verify <書き出し先>      できたフォルダとエイリアスの指す先を JSON で出す
//   padtool window <プロセス番号>    そのアプリの窓の番号を出す（画面を撮るのに使う）

func emit(_ object: Any) {
    let data = try! JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
    FileHandle.standardOutput.write(data)
    FileHandle.standardOutput.write(Data("\n".utf8))
}

func fail(_ message: String, code: Int32) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(code)
}

let arguments = Array(CommandLine.arguments.dropFirst())
guard let command = arguments.first else {
    fail("usage: padtool inspect [record] | padtool verify <root>", code: 64)
}

switch command {
case "inspect":
    let url: URL
    if arguments.count >= 2 {
        url = URL(fileURLWithPath: arguments[1])
    } else if let found = RecordLocator.defaultRecordURL() {
        url = found
    } else {
        fail("could not determine the record location", code: 2)
    }
    do {
        let record = try RecordReader.read(from: url)
        emit([
            "found": true,
            "path": url.path,
            "folders": record.folders.map { folder in
                ["title": folder.title, "apps": folder.apps.map { ["title": $0.title, "bundleID": $0.bundleID] }]
            },
            "looseApps": record.looseApps.map { ["title": $0.title, "bundleID": $0.bundleID] },
        ])
    } catch RecordError.notFound {
        emit(["found": false, "path": url.path])
    } catch {
        fail("unreadable: \(error)", code: 2)
    }

case "verify":
    guard arguments.count >= 2 else { fail("usage: padtool verify <root>", code: 64) }
    let root = URL(fileURLWithPath: arguments[1], isDirectory: true)
    let fileManager = FileManager.default
    var folders: [String: Any] = [:]
    let names: [String]
    do {
        names = try fileManager.contentsOfDirectory(atPath: root.path)
    } catch {
        fail("cannot list \(root.path): \(error.localizedDescription)", code: 2)
    }
    for name in names where !name.hasPrefix(".") {
        let folder = root.appendingPathComponent(name)
        let entries = ((try? fileManager.contentsOfDirectory(atPath: folder.path)) ?? []).filter { !$0.hasPrefix(".") }
        folders[name] = entries.sorted().map { entry -> [String: Any] in
            let url = folder.appendingPathComponent(entry)
            var item: [String: Any] = ["name": entry, "isAlias": AliasWriter.isAlias(url)]
            if let target = try? AliasWriter.resolve(url) { item["target"] = target.resolvingSymlinksInPath().path }
            if let original = AliasWriter.originalPath(of: url) { item["originalPath"] = original }
            return item
        }
    }
    var result: [String: Any] = ["root": root.path, "folders": folders]
    do {
        if let manifest = try Manifest.load(from: root) {
            result["manifest"] = ["seen": manifest.seen, "version": manifest.version]
        }
    } catch {
        fail("manifest unreadable: \(error)", code: 2)
    }
    emit(result)

case "window":
    guard arguments.count >= 2, let pid = Int(arguments[1]) else { fail("usage: padtool window <pid>", code: 64) }
    let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
    let windows = info.filter {
        ($0[kCGWindowOwnerPID as String] as? Int) == pid && ($0[kCGWindowLayer as String] as? Int) == 0
    }
    // いちばん大きい窓を選ぶ
    func area(_ window: [String: Any]) -> Double {
        let bounds = window[kCGWindowBounds as String] as? [String: Any] ?? [:]
        return ((bounds["Width"] as? Double) ?? 0) * ((bounds["Height"] as? Double) ?? 0)
    }
    guard let main = windows.max(by: { area($0) < area($1) }), let number = main[kCGWindowNumber as String] as? Int else {
        fail("no window for pid \(pid)", code: 3)
    }
    print(number)

default:
    fail("unknown command: \(command)", code: 64)
}

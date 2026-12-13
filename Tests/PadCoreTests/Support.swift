import Foundation
import Testing
@testable import PadCore

/// テストごとの作業フォルダ。終わったら消す。
final class Workspace {
    let url: URL

    init() throws {
        // /var → /private/var の言い換えで食い違わないよう、実際の場所にそろえる
        url = FileManager.default.temporaryDirectory.resolvingSymlinksInPath()
            .appendingPathComponent("padtest-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    func folder(_ name: String) throws -> URL {
        let folder = url.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}

enum Fixture {
    static let prefix = "test.kakuu."

    static var repositoryRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    }

    /// scripts/make_fixture.py で架空データの記録を作り、その場所を返す。
    static func record(_ kind: String, in workspace: Workspace) throws -> URL {
        let out = workspace.url.appendingPathComponent("record-\(kind)", isDirectory: true)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = [
            "python3", repositoryRoot.appendingPathComponent("scripts/make_fixture.py").path, "record", kind, out.path,
        ]
        process.standardOutput = FileHandle.nullDevice
        let errors = Pipe()
        process.standardError = errors
        try process.run()
        process.waitUntilExit()
        if process.terminationStatus != 0 {
            let message = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
            Issue.record("make_fixture.py failed: \(message)")
        }
        return out.appendingPathComponent("db")
    }

    /// 中身が Info.plist だけの架空のアプリを作る。
    @discardableResult
    static func app(_ name: String, id: String, in folder: URL) throws -> InstalledApp {
        let app = folder.appendingPathComponent("\(name).app", isDirectory: true)
        let contents = app.appendingPathComponent("Contents", isDirectory: true)
        try FileManager.default.createDirectory(at: contents, withIntermediateDirectories: true)
        let plist: [String: Any] = ["CFBundleIdentifier": prefix + id, "CFBundleName": name, "CFBundlePackageType": "APPL"]
        try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            .write(to: contents.appendingPathComponent("Info.plist"))
        return InstalledApp(name: name, bundleID: prefix + id, url: app)
    }

    static func fileNames(in folder: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? [])
            .filter { !$0.hasPrefix(".") }.sorted()
    }

    static func digest(of url: URL) throws -> Data {
        try Data(contentsOf: url)
    }
}

import Foundation

public enum ExportError: Error, Equatable, Sendable {
    /// 書き出し先に問題があるので、何も作らなかった。
    case blocked(DestinationProblem)
    /// 作るものが1つも無い。
    case nothingToExport
    /// 途中で失敗した。それまでに作った分は残っている。
    case failed(aliasesCreated: Int, path: String, reason: String)
}

/// 書き出し計画どおりに、フォルダとエイリアスを作る。すでにある物は上書きしない。
public enum Exporter {
    public static func run(_ plan: ExportPlan, fileManager: FileManager = .default) throws -> ExportResult {
        if let problem = plan.problem { throw ExportError.blocked(problem) }
        guard !plan.folders.isEmpty else { throw ExportError.nothingToExport }

        // 計画を作ってから実行までの間に、同じ名前の物ができていないか確かめ直す
        var isDirectory: ObjCBool = false
        if fileManager.fileExists(atPath: plan.root.path, isDirectory: &isDirectory) {
            guard isDirectory.boolValue else { throw ExportError.blocked(.notADirectory) }
            let clashes = plan.folders.map(\.name).filter {
                fileManager.fileExists(atPath: plan.root.appendingPathComponent($0).path)
            }
            guard clashes.isEmpty else { throw ExportError.blocked(.existingFolders(clashes)) }
        }

        var aliases = 0
        var current = plan.root
        do {
            try fileManager.createDirectory(at: plan.root, withIntermediateDirectories: true)
            for folder in plan.folders {
                current = plan.root.appendingPathComponent(folder.name, isDirectory: true)
                try fileManager.createDirectory(at: current, withIntermediateDirectories: false)
                for item in folder.items {
                    guard let target = item.target else { continue }
                    let location = current.appendingPathComponent(item.name, isDirectory: false)
                    try AliasWriter.write(target: target, at: location)
                    aliases += 1
                }
            }
            current = Manifest.url(in: plan.root)
            try Manifest(seen: plan.seen).save(to: plan.root)
        } catch {
            throw ExportError.failed(aliasesCreated: aliases, path: current.path, reason: error.localizedDescription)
        }

        return ExportResult(root: plan.root, foldersCreated: plan.folders.count, aliasesCreated: aliases)
    }
}

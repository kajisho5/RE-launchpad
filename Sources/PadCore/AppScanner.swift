import Foundation

/// いま入っているアプリを集める役。テストでは差し替える。
public protocol AppScanning: Sendable {
    func installedApps() -> [InstalledApp]
}

/// 決まったフォルダの中の .app を集める。
public struct DirectoryAppScanner: AppScanning {
    public let roots: [URL]

    public init(roots: [URL]) {
        self.roots = roots
    }

    /// Mac のふつうのアプリ置き場。
    public static var standardRoots: [URL] {
        [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            URL(fileURLWithPath: "/System/Applications", isDirectory: true),
            // Safari など、OS とは別に更新されるアプリの置き場
            URL(fileURLWithPath: "/System/Cryptexes/App/System/Applications", isDirectory: true),
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications", isDirectory: true),
        ]
    }

    public func installedApps() -> [InstalledApp] {
        var found: [InstalledApp] = []
        var seen = Set<String>()
        for root in roots {
            collect(in: root, depth: 0, into: &found, seen: &seen)
        }
        return found
    }

    /// 置き場の直下と、その中のフォルダ（「ユーティリティ」など）まで見る。.app の中には入らない。
    private func collect(in directory: URL, depth: Int, into found: inout [InstalledApp], seen: inout Set<String>) {
        let fileManager = FileManager.default
        guard let entries = try? fileManager.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles]
        ) else { return } // 置き場が無い・読めないときは、そこにアプリは無いものとして扱う

        for entry in entries.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            if entry.pathExtension.lowercased() == "app" {
                guard let bundleID = Self.bundleID(ofAppAt: entry) else { continue }
                guard seen.insert(bundleID.lowercased()).inserted else { continue }
                found.append(InstalledApp(name: Self.displayName(ofAppAt: entry), bundleID: bundleID, url: entry))
            } else if depth < 2 {
                let isDirectory = (try? entry.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
                if isDirectory { collect(in: entry, depth: depth + 1, into: &found, seen: &seen) }
            }
        }
    }

    static func bundleID(ofAppAt url: URL) -> String? {
        let plist = url.appendingPathComponent("Contents/Info.plist")
        guard let data = try? Data(contentsOf: plist),
              let object = try? PropertyListSerialization.propertyList(from: data, format: nil),
              let dictionary = object as? [String: Any],
              let bundleID = dictionary["CFBundleIdentifier"] as? String,
              !bundleID.isEmpty
        else { return nil }
        return bundleID
    }

    static func displayName(ofAppAt url: URL) -> String {
        var name = FileManager.default.displayName(atPath: url.path)
        if name.lowercased().hasSuffix(".app") { name.removeLast(4) }
        return name
    }
}

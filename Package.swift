// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RELaunchpad",
    platforms: [.macOS(.v26)],
    targets: [
        // 画面を持たない中身。記録の読み取り、書き出し計画、エイリアス作成、更新。
        .target(name: "PadCore"),
        // 画面（SwiftUI）。.app への組み立ては scripts/build_app.sh。
        .executableTarget(name: "RELaunchpad", dependencies: ["PadCore"]),
        // 確認用の小さなコマンド。配布物には入れない。
        .executableTarget(name: "padtool", dependencies: ["PadCore"]),
        .testTarget(name: "PadCoreTests", dependencies: ["PadCore"]),
    ]
)

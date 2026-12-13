// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RELaunchpad",
    platforms: [.macOS(.v26)],
    dependencies: [
        // 自動アップデート。更新ファイルが本物かを確かめる所は、自作せず実績のある Sparkle に任せる。
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.10.1"),
    ],
    targets: [
        // 画面を持たない中身。記録の読み取り、書き出し計画、エイリアス作成、更新。
        .target(name: "PadCore"),
        // 画面（SwiftUI）。.app への組み立ては scripts/build_app.sh。
        .executableTarget(
            name: "RELaunchpad",
            dependencies: ["PadCore", .product(name: "Sparkle", package: "Sparkle")]
        ),
        // 確認用の小さなコマンド。配布物には入れない。
        .executableTarget(name: "padtool", dependencies: ["PadCore"]),
        .testTarget(name: "PadCoreTests", dependencies: ["PadCore"]),
    ]
)

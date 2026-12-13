import AppKit
import SwiftUI

/// 色の決まり。正常なときは地と文字の色だけ。人が手を出す所にだけ色を付ける。
/// 明るい画面・暗い画面の両方で読める値にしてある。
enum Theme {
    /// 注意：消えたアプリ。そのまま進められる。
    static let warn = dynamic(light: 0xA35400, dark: 0xFFB340)
    /// 停止：同じ名前のフォルダがある。直さないと進めない。
    static let stop = dynamic(light: 0xB3261E, dark: 0xFF6B61)

    private static func dynamic(light: Int, dark: Int) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            let value = isDark ? dark : light
            return NSColor(
                srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
                green: CGFloat((value >> 8) & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

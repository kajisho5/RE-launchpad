import Foundation

/// 画面の言葉を引く。言葉そのものは App/ja.lproj と App/en.lproj の Localizable.strings にある。
func L(_ key: String, _ arguments: CVarArg...) -> String {
    let format = Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    return arguments.isEmpty ? format : String(format: format, locale: .current, arguments: arguments)
}

import SwiftUI

@main
struct RELaunchpadApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        Window("RE-launchpad", id: "main") {
            RootView(model: model)
                .frame(minWidth: 820, minHeight: 560)
                .preferredColorScheme(colorScheme)
        }
        .defaultSize(width: 940, height: 660)
        .windowResizability(.contentMinSize)
    }

    /// ふだんは Mac の設定に従う。自動テストで画面を撮るときだけ、明るい・暗いを指定する。
    private var colorScheme: ColorScheme? {
        switch model.appearance {
        case "dark": .dark
        case "light": .light
        default: nil
        }
    }
}

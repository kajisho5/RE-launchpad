import AppKit
import SwiftUI

/// 起動のしかたを自分で決めるので、SwiftUI の App ではなく AppKit の流儀で始める。
/// （分類フォルダがあれば全画面のひらく画面、無ければふつうの窓を出す）
@main
enum Main {
    @MainActor private static let delegate = AppDelegate()

    @MainActor
    static func main() {
        let app = NSApplication.shared
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: AppModel?
    private var mainWindow: NSWindow?
    private var launcher: LauncherWindowController?
    private var updater: AppUpdater?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let model = AppModel()
        self.model = model
        let opensLauncher = model.opensLauncher
        if !model.skipsUpdateCheck {
            let updater = AppUpdater(installsNow: model.installsUpdateNow)
            updater.holdsBackWindows = opensLauncher
            updater.start()
            self.updater = updater
        }
        NSApp.mainMenu = MainMenu.make(updater: updater)
        if opensLauncher {
            showLauncher(model)
            updater?.probeIfDue()
        } else {
            showMainWindow(model)
        }
        NSApp.activate()
    }

    /// ひらく画面は全部の窓の上に出しているので、ほかのアプリに移ったら閉じる（画面をふさいだままにしない）。
    func applicationDidResignActive(_ notification: Notification) {
        if launcher != nil { NSApp.terminate(nil) }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    private func showLauncher(_ model: AppModel) {
        let launcherModel = model.makeLauncherModel()
        launcherModel.onQuit = { NSApp.terminate(nil) }
        launcherModel.onSetup = { [weak self] in self?.leaveLauncher(model) }
        launcherModel.onUpdateApp = { [weak self] in
            self?.leaveLauncher(model)
            self?.updater?.checkNow()
        }
        launcherModel.updateVersion = updater?.pendingVersion
        updater?.onFoundUpdate = { [weak launcherModel] version in launcherModel?.updateVersion = version }
        let controller = LauncherWindowController(model: launcherModel)
        launcher = controller
        controller.show()
    }

    /// ひらく画面をやめて、ふつうの窓に移る。
    private func leaveLauncher(_ model: AppModel) {
        // 先に窓を出してから閉じる（最後の窓が閉じたと見なされて、アプリが終わらないように）
        showMainWindow(model)
        launcher?.close()
        launcher = nil
        updater?.holdsBackWindows = false
    }

    private func showMainWindow(_ model: AppModel) {
        let host = NSHostingController(rootView: RootView(model: model).frame(minWidth: 820, minHeight: 560))
        host.sceneBridgingOptions = [.title, .toolbars]
        let window = NSWindow(contentViewController: host)
        window.title = "RE-launchpad"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        // ふだんは Mac の設定に従う。自動テストで画面を撮るときだけ、明るい・暗いを指定する。
        switch model.appearance {
        case "dark": window.appearance = NSAppearance(named: .darkAqua)
        case "light": window.appearance = NSAppearance(named: .aqua)
        default: break
        }
        window.setContentSize(NSSize(width: 940, height: 660))
        window.center()
        mainWindow = window
        window.makeKeyAndOrderFront(nil)
    }
}

/// メニューバー。SwiftUI の App を使わないので、要る物だけ自分で並べる。
@MainActor
enum MainMenu {
    static func make(updater: AppUpdater?) -> NSMenu {
        let main = NSMenu()

        let app = NSMenu()
        app.addItem(withTitle: L("menu.about"), action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        if let updater {
            let check = app.addItem(withTitle: L("menu.checkUpdates"), action: updater.checkAction, keyEquivalent: "")
            check.target = updater.checkTarget
        }
        app.addItem(.separator())
        app.addItem(withTitle: L("menu.hide"), action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(.separator())
        app.addItem(withTitle: L("menu.quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        add(app, title: "RE-launchpad", to: main)

        let edit = NSMenu(title: L("menu.edit"))
        edit.addItem(withTitle: L("menu.copy"), action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: L("menu.selectAll"), action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        add(edit, title: L("menu.edit"), to: main)

        let window = NSMenu(title: L("menu.window"))
        window.addItem(withTitle: L("menu.minimize"), action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        window.addItem(withTitle: L("menu.close"), action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        add(window, title: L("menu.window"), to: main)
        NSApp.windowsMenu = window

        return main
    }

    private static func add(_ menu: NSMenu, title: String, to main: NSMenu) {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = menu
        main.addItem(item)
    }
}

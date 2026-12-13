import AppKit
import SwiftUI

/// 画面全体を覆う、枠なしの窓。メニューバーと Dock の上に出す。
final class LauncherWindow: NSWindow {
    /// キーを受け取る。処理したら true を返す。
    var onKey: ((UInt16) -> Bool)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func keyDown(with event: NSEvent) {
        if onKey?(event.keyCode) != true { super.keyDown(with: event) }
    }

    override func cancelOperation(_ sender: Any?) {
        _ = onKey?(KeyCode.escape)
    }
}

enum KeyCode {
    static let escape: UInt16 = 53
    static let returnKey: UInt16 = 36
    static let enter: UInt16 = 76
    static let left: UInt16 = 123
    static let right: UInt16 = 124
    static let down: UInt16 = 125
    static let up: UInt16 = 126
}

@MainActor
final class LauncherWindowController {
    private let model: LauncherModel
    private var window: LauncherWindow?

    init(model: LauncherModel) {
        self.model = model
    }

    func show() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else {
            // 画面が1つも無い。出す場所が無いので、ふつうの窓のほうへ進む。
            model.onSetup?()
            return
        }
        let window = LauncherWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 1)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.fullScreenAuxiliary, .stationary]
        // 後ろを暗くぼかして白い文字を載せるので、Mac の設定に関係なく暗い表示にそろえる
        window.appearance = NSAppearance(named: .darkAqua)
        window.title = "RE-launchpad"

        let backdrop = NSVisualEffectView(frame: NSRect(origin: .zero, size: screen.frame.size))
        backdrop.material = .fullScreenUI
        backdrop.blendingMode = .behindWindow
        backdrop.state = .active
        let host = NSHostingView(rootView: LauncherView(model: model))
        host.frame = backdrop.bounds
        host.autoresizingMask = [.width, .height]
        backdrop.addSubview(host)
        window.contentView = backdrop

        window.onKey = { [model] code in model.handleKey(code) }
        window.setFrame(screen.frame, display: true)
        self.window = window
        window.makeKeyAndOrderFront(nil)
        model.load()
    }

    func close() {
        window?.orderOut(nil)
        window = nil
    }
}

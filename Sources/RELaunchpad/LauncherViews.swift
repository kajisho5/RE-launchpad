import AppKit
import PadCore
import SwiftUI

/// ひらく画面。分類は小さなアイコン入りの札、未分類のアプリはそのまま並べる。
struct LauncherView: View {
    let model: LauncherModel

    static let cellWidth: CGFloat = 132
    static let cellSpacing: CGFloat = 22
    static let iconSize: CGFloat = 84

    var body: some View {
        GeometryReader { proxy in
            let columns = Self.columns(for: proxy.size.width)
            ZStack {
                // 後ろを暗くして、白い文字を読めるようにする。何もない所を押すと閉じる。
                Color.black.opacity(0.42)
                    .contentShape(Rectangle())
                    .onTapGesture { model.cancel() }
                    .accessibilityHidden(true)

                switch model.stage {
                case .loading:
                    ProgressView().controlSize(.large)
                case .ready:
                    grid(columns: columns, height: proxy.size.height)
                        .blur(radius: model.openGroup == nil ? 0 : 8)
                        .opacity(model.openGroup == nil ? 1 : 0.3)
                        .allowsHitTesting(model.openGroup == nil)
                        .accessibilityHidden(model.openGroup != nil)
                    if let group = model.openGroup {
                        OpenFolderView(model: model, group: group, maxHeight: proxy.size.height * 0.56)
                    }
                case .empty:
                    MessageView(symbol: "tray", title: L("launcher.empty.title"), detail: L("launcher.empty.detail")) {
                        Button(L("action.reveal")) { model.revealRoot() }
                            .buttonStyle(.glass)
                    }
                case .unreadable(let reason):
                    MessageView(
                        symbol: "exclamationmark.triangle", title: L("launcher.unreadable.title"),
                        detail: L("launcher.unreadable.detail", reason), tint: Theme.stop
                    ) {
                        Button(L("action.reveal")) { model.revealRoot() }
                            .buttonStyle(.glass)
                    }
                }
            }
            .overlay(alignment: .bottom) { LauncherBar(model: model) }
            .onChange(of: columns, initial: true) { _, value in model.columns = value }
        }
        .ignoresSafeArea()
        .animation(.easeOut(duration: 0.18), value: model.openGroup)
    }

    static func columns(for width: CGFloat) -> Int {
        let usable = width - 160
        return max(3, min(7, Int((usable + cellSpacing) / (cellWidth + cellSpacing))))
    }

    private func grid(columns: Int, height: CGFloat) -> some View {
        ScrollViewReader { reader in
            ScrollView {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(Self.cellWidth), spacing: Self.cellSpacing), count: columns),
                    spacing: 30
                ) {
                    ForEach(Array(model.entries.enumerated()), id: \.element.id) { index, entry in
                        let selected = model.openGroup == nil && model.selection == index
                        switch entry {
                        case .group(let group):
                            FolderTile(model: model, group: group, isSelected: selected)
                        case .item(let item):
                            LauncherCell(model: model, item: item, isSelected: selected)
                        }
                    }
                }
                .padding(.top, 96)
                .padding(.bottom, 130)
                .frame(maxWidth: .infinity, minHeight: height, alignment: .top)
                .background {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { model.cancel() }
                        .accessibilityHidden(true)
                }
            }
            .scrollIndicators(.never)
            .onChange(of: model.selection) { _, selection in
                guard model.openGroup == nil, let selection, model.entries.indices.contains(selection) else { return }
                reader.scrollTo(model.entries[selection].id)
            }
        }
    }
}

/// 選んでいるときの、うっすらした下地。
private struct SelectionBackground: ViewModifier {
    let isSelected: Bool

    func body(content: Content) -> some View {
        content
            .padding(.vertical, 10)
            .frame(width: LauncherView.cellWidth)
            .background(
                Color.white.opacity(isSelected ? 0.16 : 0),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct LauncherLabel: View {
    let text: String
    var color: Color = .white

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(color)
            .lineLimit(1)
            .truncationMode(.tail)
            .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
            .padding(.horizontal, 6)
    }
}

/// アプリ1つ。押すと開く。見つからないものは点線の空枠。
struct LauncherCell: View {
    let model: LauncherModel
    let item: ShelfItem
    let isSelected: Bool

    var body: some View {
        Button {
            model.press(item)
        } label: {
            VStack(spacing: 9) {
                if let app = item.appURL {
                    Image(nsImage: model.icon(for: app))
                        .resizable()
                        .interpolation(.high)
                        .frame(width: LauncherView.iconSize, height: LauncherView.iconSize)
                } else {
                    MissingIcon(size: LauncherView.iconSize - 10)
                        .padding(5)
                }
                LauncherLabel(text: item.name, color: item.appURL == nil ? Theme.warn : .white)
            }
            .modifier(SelectionBackground(isSelected: isSelected))
        }
        .buttonStyle(.plain)
        .id(LauncherEntry.item(item).id)
        .accessibilityLabel(item.appURL == nil ? L("a11y.missing", item.name) : item.name)
    }
}

struct MissingIcon: View {
    let size: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
        shape
            .strokeBorder(Theme.warn, style: StrokeStyle(lineWidth: 1.6, dash: [5, 4]))
            .background(Theme.warn.opacity(0.10), in: shape)
            .overlay {
                Image(systemName: "xmark")
                    .font(.system(size: size * 0.28, weight: .semibold))
                    .foregroundStyle(Theme.warn)
            }
            .frame(width: size, height: size)
    }
}

/// 分類の札。中のアプリを小さく9つまで見せる。押すと開く。
struct FolderTile: View {
    let model: LauncherModel
    let group: ShelfGroup
    let isSelected: Bool

    var body: some View {
        Button {
            model.open(group)
        } label: {
            VStack(spacing: 9) {
                tile
                LauncherLabel(text: group.name)
            }
            .modifier(SelectionBackground(isSelected: isSelected))
        }
        .buttonStyle(.plain)
        .id(LauncherEntry.group(group).id)
        .accessibilityLabel(L("a11y.folder", group.name, group.items.count))
    }

    private var tile: some View {
        let size = LauncherView.iconSize
        let mini = size * 0.235
        let shape = RoundedRectangle(cornerRadius: size * 0.235, style: .continuous)
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(mini), spacing: size * 0.05), count: 3), spacing: size * 0.05) {
            ForEach(group.items.prefix(9)) { item in
                if let app = item.appURL {
                    Image(nsImage: model.icon(for: app))
                        .resizable()
                        .interpolation(.high)
                        .frame(width: mini, height: mini)
                } else {
                    MissingIcon(size: mini)
                }
            }
        }
        .padding(size * 0.1)
        .frame(width: size, height: size, alignment: .top)
        .background(Color.white.opacity(0.20), in: shape)
        .overlay { shape.strokeBorder(Color.white.opacity(0.30), lineWidth: 1) }
    }
}

/// 開いた分類。名前と、中のアプリ。
struct OpenFolderView: View {
    let model: LauncherModel
    let group: ShelfGroup
    let maxHeight: CGFloat

    var body: some View {
        let columns = min(group.items.count, LauncherModel.groupColumnLimit)
        let rows = (group.items.count + columns - 1) / max(columns, 1)
        let rowHeight: CGFloat = 138
        let needed = CGFloat(rows) * rowHeight
        ZStack {
            // フォルダの外を押すと閉じる
            Color.black.opacity(0.001)
                .contentShape(Rectangle())
                .onTapGesture { model.closeGroup() }
                .accessibilityHidden(true)

            VStack(spacing: 18) {
                Text(group.name)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.4), radius: 2, y: 1)
                    .accessibilityAddTraits(.isHeader)

                ScrollView {
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.fixed(LauncherView.cellWidth), spacing: 14), count: max(columns, 1)),
                        spacing: 8
                    ) {
                        ForEach(Array(group.items.enumerated()), id: \.element.id) { index, item in
                            LauncherCell(model: model, item: item, isSelected: model.selection == index)
                        }
                    }
                    .padding(.horizontal, 26)
                    .padding(.vertical, 20)
                }
                .scrollIndicators(.never)
                .frame(height: min(needed, maxHeight) + 40)
                .fixedSize(horizontal: true, vertical: false)
                .glassEffect(.regular, in: .rect(cornerRadius: 34))

                if group.missingCount > 0 {
                    Text(L("launcher.folder.missing", group.missingCount))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.warn)
                }
            }
            .padding(.bottom, 60)
        }
        .transition(.opacity.combined(with: .scale(scale: 0.94)))
    }
}

/// 下の帯。ふだんは右下に小さな入口だけ。変わりや知らせがあるときだけ、帯を出す。
struct LauncherBar: View {
    let model: LauncherModel

    var body: some View {
        ZStack(alignment: .bottom) {
            if let text = model.message ?? noticeText {
                HStack(spacing: 14) {
                    Text(text)
                        .font(.callout)
                        .foregroundStyle(model.message == nil ? Color.white : Theme.warn)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if model.message == nil {
                        Button(L("launcher.update")) { model.setup() }
                            .buttonStyle(.glassProminent)
                    }
                }
                .controlSize(.large)
                .padding(.leading, 22)
                .padding(.trailing, model.message == nil ? 10 : 22)
                .frame(minHeight: 56)
                .glassEffect(.regular, in: .capsule)
                .frame(maxWidth: 760)
                .padding(.bottom, 26)
            } else if model.stage != .loading {
                Button(L("launcher.update.quiet")) { model.setup() }
                    .buttonStyle(.plain)
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.72))
                    .padding(.trailing, 30)
                    .padding(.bottom, 26)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .bottomLeading) {
            if let version = model.updateVersion {
                Button(L("launcher.appUpdate", version)) { model.updateApp() }
                    .buttonStyle(.plain)
                    .font(.callout)
                    .foregroundStyle(.white.opacity(0.72))
                    .padding(.leading, 30)
                    .padding(.bottom, 26)
            }
        }
    }

    private var noticeText: String? {
        guard let notice = model.notice else { return nil }
        if notice.added > 0, notice.removed > 0 { return L("launcher.notice.both", notice.added, notice.removed) }
        if notice.added > 0 { return L("launcher.notice.added", notice.added) }
        return L("launcher.notice.removed", notice.removed)
    }
}

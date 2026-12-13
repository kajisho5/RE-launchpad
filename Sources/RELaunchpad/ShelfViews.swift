import AppKit
import PadCore
import SwiftUI

/// 見出しと、右肩の小さな合計。
struct ShelfHeader: View {
    let title: String
    let summary: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 26, weight: .bold))
            Spacer(minLength: 16)
            Text(summary)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 14)
    }
}

/// フォルダ1つ分の行。左に名前と状態、右に中身を並べる。
struct ShelfRow<Cells: View>: View {
    let title: String
    var titleColor: Color = .primary
    let note: String
    var noteColor: Color = .secondary
    @ViewBuilder var cells: Cells

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(titleColor)
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(noteColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(width: 190, alignment: .leading)
                .padding(.top, 20)
                .padding(.trailing, 10)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 104, maximum: 140), spacing: 6)], alignment: .leading, spacing: 14) {
                    cells
                }
                .padding(.vertical, 16)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

/// アプリ1つ。アイコンと名前。見つからないものは点線の空枠にする。
struct AppCell: View {
    let name: String
    /// アプリの場所。nil なら「見つからない」。
    let location: URL?
    var caption: String?

    var body: some View {
        VStack(spacing: 7) {
            if let location {
                Image(nsImage: NSWorkspace.shared.icon(forFile: location.path))
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 52, height: 52)
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.warn, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    .background(Theme.warn.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.warn)
                    }
                    .frame(width: 48, height: 48)
                    .padding(2)
            }
            Text(name)
                .font(.caption)
                .foregroundStyle(location == nil ? Theme.warn : .primary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            if let caption {
                Text(caption)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(location == nil ? L("a11y.missing", name) : name)
    }
}

/// 下に浮かせる操作の帯。左に書き出し先、右に実行のボタン。
struct ActionBar: View {
    let destinationLabel: String
    let destination: String
    var onChange: (() -> Void)?
    let status: String
    var statusColor: Color = .secondary
    let actionTitle: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(destinationLabel)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Label(destination, systemImage: "folder")
                    .font(.callout.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            if let onChange {
                Button(L("action.change"), action: onChange)
                    .buttonStyle(.glass)
            }
            Spacer(minLength: 12)
            Text(status)
                .font(.caption)
                .foregroundStyle(statusColor)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
            Button(actionTitle, action: action)
                .buttonStyle(.glassProminent)
                .disabled(!isEnabled)
                .keyboardShortcut(.defaultAction)
        }
        .controlSize(.large)
        .padding(.leading, 22)
        .padding(.trailing, 12)
        .frame(height: 60)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 14)
        .padding(.bottom, 14)
    }
}

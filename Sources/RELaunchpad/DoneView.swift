import SwiftUI

/// できた場面。作った数と、Dock への置き方。
struct DoneView: View {
    let model: AppModel
    let title: String
    let summary: String
    let root: URL
    let showsDockGuide: Bool

    var body: some View {
        VStack(spacing: 22) {
            VStack(spacing: 10) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.title.bold())
                Text(summary)
                    .foregroundStyle(.secondary)
            }
            if showsDockGuide {
                DockGuide(folderName: root.lastPathComponent)
            }
            Button(L("action.reveal")) { model.revealInFinder(root) }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .keyboardShortcut(.defaultAction)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Dock への置き方の図解。フォルダを、区切り線とゴミ箱の間に落とす。
struct DockGuide: View {
    let folderName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(L("dock.title"))
                .font(.headline)

            VStack(spacing: 6) {
                VStack(spacing: 2) {
                    Image(systemName: "folder.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.tint)
                    Text(folderName)
                        .font(.caption2)
                }
                .padding(.leading, 196)
                Image(systemName: "arrow.down")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.tint)
                    .padding(.leading, 196)
                HStack(spacing: 9) {
                    ForEach(0..<5, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(.quaternary)
                            .frame(width: 32, height: 32)
                    }
                    Rectangle()
                        .fill(.secondary)
                        .frame(width: 1, height: 28)
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(.tint, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        .frame(width: 32, height: 32)
                    Image(systemName: "trash")
                        .font(.system(size: 18))
                        .foregroundStyle(.secondary)
                        .frame(width: 32, height: 32)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .glassEffect(.regular, in: .rect(cornerRadius: 18))
            }
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                step(1, L("dock.step1"))
                step(2, L("dock.step2", folderName))
                step(3, L("dock.step3"))
            }
        }
        .padding(24)
        .frame(maxWidth: 560)
        .background(.quinary, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(verbatim: "\(number)")
                .font(.callout.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 14, alignment: .trailing)
            Text(text)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

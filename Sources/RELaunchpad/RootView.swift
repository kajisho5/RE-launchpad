import PadCore
import SwiftUI

/// 場面に合わせて中身を切り替える。
struct RootView: View {
    let model: AppModel

    var body: some View {
        content
            .containerBackground(.thinMaterial, for: .window)
            .task { model.start() }
    }

    @ViewBuilder
    private var content: some View {
        switch model.stage {
        case .searching, .working:
            ProgressView()
                .controlSize(.large)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .noRecord(let problem):
            NoRecordView(model: model, problem: problem)
        case .review(let plan):
            ReviewView(model: model, plan: plan)
        case .update(let plan, let manifest):
            UpdateView(model: model, plan: plan, manifest: manifest)
        case .exported(let result):
            DoneView(
                model: model,
                title: L("done.export.title"),
                summary: L("done.export.summary", result.foldersCreated, result.aliasesCreated),
                root: result.root,
                showsDockGuide: true
            )
        case .updated(let result):
            DoneView(
                model: model,
                title: L("done.update.title"),
                summary: L("done.update.summary", result.added, result.removed),
                root: result.root,
                showsDockGuide: false
            )
        case .failed(let title, let detail, let root):
            MessageView(symbol: "exclamationmark.triangle", title: title, detail: detail, tint: Theme.stop) {
                if let root {
                    Button(L("action.reveal")) { model.revealInFinder(root) }
                        .buttonStyle(.glass)
                }
            }
        }
    }
}

/// 真ん中に、絵・見出し・説明・ボタンを置く形。
struct MessageView<Actions: View>: View {
    let symbol: String
    let title: String
    let detail: String
    var tint: Color = .secondary
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(title)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text(detail)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .textSelection(.enabled)
                .frame(maxWidth: 520)
            HStack(spacing: 12) { actions }
                .controlSize(.large)
                .padding(.top, 8)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// 記録が見つからない・読めない・空のとき。
struct NoRecordView: View {
    let model: AppModel
    let problem: RecordProblem

    var body: some View {
        MessageView(symbol: symbol, title: title, detail: detail) {
            Button(L(problem == .notFound ? "action.chooseRecord" : "action.chooseAnotherRecord")) {
                model.chooseRecord()
            }
            .buttonStyle(.glassProminent)
        }
    }

    private var symbol: String {
        switch problem {
        case .notFound: "questionmark.folder"
        case .unreadable, .unexpected: "exclamationmark.triangle"
        case .empty: "tray"
        }
    }

    private var title: String {
        switch problem {
        case .notFound: L("record.notFound.title")
        case .unreadable: L("record.unreadable.title")
        case .unexpected: L("record.unexpected.title")
        case .empty: L("record.empty.title")
        }
    }

    private var detail: String {
        switch problem {
        case .notFound: L("record.notFound.detail")
        case .unreadable(let reason): L("record.unreadable.detail", reason)
        case .unexpected(let reason): L("record.unexpected.detail", reason)
        case .empty: L("record.empty.detail")
        }
    }
}

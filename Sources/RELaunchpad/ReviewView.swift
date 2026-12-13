import PadCore
import SwiftUI

/// 確かめる場面。全部のフォルダを開いた形で縦に並べる。
struct ReviewView: View {
    let model: AppModel
    let plan: ExportPlan

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ShelfHeader(
                    title: L("review.title"),
                    summary: L("review.summary", plan.folders.count, plan.aliasCount + plan.missingCount)
                )
                ForEach(plan.folders) { folder in
                    ShelfRow(
                        title: folder.name,
                        titleColor: folder.conflicts ? Theme.stop : .primary,
                        note: note(for: folder),
                        noteColor: folder.conflicts ? Theme.stop : (folder.missingCount > 0 ? Theme.warn : .secondary)
                    ) {
                        ForEach(folder.items) { item in
                            AppCell(name: item.name, location: item.target)
                        }
                    }
                }
                Divider()
            }
            .padding(.horizontal, 44)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ActionBar(
                destinationLabel: L("bar.destination"),
                destination: model.rootDisplay,
                onChange: { model.chooseDestination() },
                status: status,
                statusColor: plan.problem == nil ? .secondary : Theme.stop,
                actionTitle: L("action.export"),
                isEnabled: plan.canExport,
                action: { model.export(plan) }
            )
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(L("action.chooseAnotherRecord")) { model.chooseRecord() }
            }
        }
    }

    private func note(for folder: PlannedFolder) -> String {
        if folder.conflicts { return L("review.folder.conflict") }
        if folder.missingCount > 0 { return L("review.folder.missing", folder.missingCount) }
        if folder.isUnsorted { return L("review.folder.unsorted", folder.items.count) }
        return L("review.folder.count", folder.items.count)
    }

    private var status: String {
        switch plan.problem {
        case .some(.notADirectory): L("bar.stopped.file")
        case .some(.existingFolders): L("bar.stopped.conflict")
        case .none: L("bar.willCreate", plan.folders.count, plan.aliasCount)
        }
    }
}

/// 開き直したときの場面。前回から変わったところだけを見せる。
struct UpdateView: View {
    let model: AppModel
    let plan: UpdatePlan
    let manifest: Manifest

    var body: some View {
        if plan.isEmpty {
            MessageView(symbol: "checkmark.circle", title: L("update.none.title"), detail: L("update.none.detail")) {
                Button(L("action.reveal")) { model.revealInFinder(plan.root) }
                    .buttonStyle(.glass)
            }
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ShelfHeader(
                        title: L("update.title"),
                        summary: L("update.summary", plan.additions.count, plan.removals.count)
                    )
                    if !plan.additions.isEmpty {
                        ShelfRow(
                            title: L("update.add.title", plan.unsortedName),
                            note: L("update.add.note", plan.additions.count)
                        ) {
                            ForEach(plan.additions) { item in
                                AppCell(name: item.name, location: item.target)
                            }
                        }
                    }
                    if !plan.removals.isEmpty {
                        ShelfRow(
                            title: L("update.remove.title"),
                            note: L("update.remove.note", plan.removals.count),
                            noteColor: Theme.warn
                        ) {
                            ForEach(plan.removals) { alias in
                                AppCell(name: alias.name, location: nil, caption: alias.folderName)
                            }
                        }
                    }
                    Divider()
                }
                .padding(.horizontal, 44)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ActionBar(
                    destinationLabel: L("bar.folder"),
                    destination: model.rootDisplay,
                    onChange: nil,
                    status: L("bar.willUpdate", plan.additions.count, plan.removals.count),
                    actionTitle: L("action.update"),
                    isEnabled: true,
                    action: { model.update(plan, manifest: manifest) }
                )
            }
        }
    }
}

import SwiftUI
import UIKit

private struct StickerStorePack: Identifiable {
    let id: String
    let name: String
    let icon: String
    let count: Int
    let category: String
    let stickers: [String]
}

private func isImageSticker(_ value: String) -> Bool {
    value.hasPrefix("http")
        || value.hasPrefix("/uploads")
        || value.hasPrefix("/emoji")
}

@ViewBuilder
private func stickerAsset(_ value: String) -> some View {
    if isImageSticker(value) {
        StickerThumb(url: value)
    } else {
        Text(value)
            .font(.title2)
            .minimumScaleFactor(0.65)
    }
}

struct StickerStore: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var catalog = StickerCatalog.shared

    @State private var serverShop: [StickerPack] = []
    @State private var mineServer = StickerMine()
    @State private var builtinIds: [String] = StickerLib.ids
    @State private var remoteIds: [String] = StickerLib.remoteIds
    @State private var category = "all"
    @State private var keyword = ""
    @State private var preview: StickerStorePack?
    @State private var addingPhoto = false
    @State private var confirmRemove: String?
    @State private var loading = true
    @State private var busyPackIds: Set<String> = []

    var body: some View {
        NavigationStack {
            List {
                myPacksSection
                singleStickersSection
                storeSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle(Tr("表情商店"))
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $keyword, prompt: Text(Tr("搜索表情包")))
            .refreshable { await load() }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(Tr("关闭"))
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu {
                        Picker(Tr("分类"), selection: $category) {
                            Text(Tr("全部")).tag("all")
                            Text(Tr("内置")).tag("builtin")
                            if !serverShop.isEmpty {
                                Text(Tr("线上")).tag("server")
                            }
                            ForEach(catalog.categories) { item in
                                Text(item.name).tag(item.id)
                            }
                        }
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease")
                    }
                    .accessibilityLabel(Tr("筛选"))

                    Button {
                        addingPhoto = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(Tr("从相册添加"))
                }
            }
        }
        .hidesTabBar()
        .task { await load() }
        .sheet(item: $preview) { pack in
            packPreview(pack)
        }
        .sheet(isPresented: $addingPhoto) {
            PhotoPicker { image in addSingle(image) }
        }
        .confirmationDialog(
            Tr("删除这个表情？"),
            isPresented: Binding(
                get: { confirmRemove != nil },
                set: { if !$0 { confirmRemove = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(Tr("删除"), role: .destructive) {
                if let sticker = confirmRemove {
                    removeSingle(sticker)
                }
                confirmRemove = nil
            }
            Button(Tr("取消"), role: .cancel) {
                confirmRemove = nil
            }
        }
    }

    private var myPacksSection: some View {
        Section {
            if installedPacks.isEmpty {
                Label(Tr("还没有添加表情包"), systemImage: "sparkles")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(installedPacks) { pack in
                    Button {
                        preview = pack
                    } label: {
                        packRow(pack)
                    }
                    .buttonStyle(.plain)
                    .swipeActions {
                        Button(role: .destructive) {
                            toggle(pack)
                        } label: {
                            Label(Tr("移除"), systemImage: "trash")
                        }
                    }
                }
            }
        } header: {
            HStack {
                Text(Tr("我的表情"))
                Spacer()
                Text("\(installedPacks.count)")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var singleStickersSection: some View {
        Section {
            if mineServer.singleList.isEmpty {
                Label(Tr("还没有加过单个表情"), systemImage: "face.smiling")
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(
                    columns: Array(
                        repeating: GridItem(.flexible(), spacing: 10),
                        count: 5
                    ),
                    spacing: 10
                ) {
                    ForEach(mineServer.singleList, id: \.self) { sticker in
                        Button {
                            confirmRemove = sticker
                        } label: {
                            stickerAsset(sticker)
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(
                                    Color(uiColor: .tertiarySystemFill),
                                    in: RoundedRectangle(cornerRadius: 10,
                                                         style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Tr("删除这个表情？"))
                    }
                }
                .padding(.vertical, 4)
            }

            Button {
                addingPhoto = true
            } label: {
                Label(Tr("从相册添加"), systemImage: "photo.badge.plus")
            }
        } header: {
            Text(Tr("单个表情"))
        }
    }

    private var storeSection: some View {
        Section {
            if storePacks.isEmpty {
                Label(
                    loading
                        ? Tr("正在加载表情包…")
                        : keyword.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? Tr("所有表情包都已添加")
                            : Tr("没有匹配的表情包"),
                    systemImage: loading ? "arrow.triangle.2.circlepath" : "checkmark.circle"
                )
                .foregroundStyle(.secondary)
            }

            ForEach(storePacks) { pack in
                HStack(spacing: 12) {
                    Button {
                        preview = pack
                    } label: {
                        packRow(pack)
                    }
                    .buttonStyle(.plain)

                    if busyPackIds.contains(pack.id) {
                        ProgressView()
                            .controlSize(.small)
                            .frame(width: 30, height: 30)
                            .accessibilityLabel(Tr("正在添加…"))
                    } else {
                        Button {
                            toggle(pack)
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 30, height: 30)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(Tr("添加"))
                    }
                }
            }
        } header: {
            HStack {
                Text(Tr("表情商店"))
                Spacer()
                Text(loading ? Tr("加载中…") : "\(storePacks.count)")
                    .foregroundStyle(.secondary)
            }
        } footer: {
            Text(Tr("轻点表情包可预览全部表情，再添加到“我的表情”。"))
        }
    }

    private func packRow(_ pack: StickerStorePack) -> some View {
        HStack(spacing: 12) {
            stickerAsset(pack.icon)
                .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text(pack.name)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text("\(pack.count) " + Tr("个表情"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint(Tr("轻点预览"))
    }

    private func packPreview(_ pack: StickerStorePack) -> some View {
        let installed = isInstalled(pack.id)

        return NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        stickerAsset(pack.icon)
                            .frame(width: 58, height: 58)
                            .background(
                                Color(uiColor: .tertiarySystemFill),
                                in: RoundedRectangle(cornerRadius: 14,
                                                     style: .continuous)
                            )

                        VStack(alignment: .leading, spacing: 4) {
                            Text(pack.name)
                                .font(.headline)
                            Text("\(pack.count) " + Tr("个表情"))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    LazyVGrid(
                        columns: Array(
                            repeating: GridItem(.flexible(), spacing: 10),
                            count: 5
                        ),
                        spacing: 10
                    ) {
                        ForEach(pack.stickers.indices, id: \.self) { index in
                            stickerAsset(pack.stickers[index])
                                .frame(maxWidth: .infinity)
                                .frame(height: 62)
                                .background(
                                    Color(uiColor: .tertiarySystemFill),
                                    in: RoundedRectangle(cornerRadius: 12,
                                                         style: .continuous)
                                )
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text(Tr("全部表情"))
                }

                Section {
                    Button {
                        toggle(pack)
                        preview = nil
                    } label: {
                        Label(
                            installed ? Tr("移除这个表情包") : Tr("添加到我的表情"),
                            systemImage: installed ? "trash" : "plus.circle.fill"
                        )
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .tint(installed ? .red : .accentColor)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(pack.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(Tr("完成")) {
                        preview = nil
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var allPacks: [StickerStorePack] {
        var result: [StickerStorePack] = BuiltinPacks.all.map { pack in
            StickerStorePack(
                id: pack.id,
                name: pack.name,
                icon: pack.icon,
                count: pack.stickers.count,
                category: "builtin",
                stickers: pack.stickers
            )
        }

        result.append(contentsOf: catalog.packs.map { pack in
            StickerStorePack(
                id: pack.id,
                name: pack.name,
                icon: pack.icon,
                count: pack.files.count,
                category: pack.category,
                stickers: pack.paths
            )
        })

        result.append(contentsOf: serverShop.compactMap { pack in
            guard let id = pack.id, !id.isEmpty else { return nil }
            let stickers = pack.stickers ?? []
            return StickerStorePack(
                id: id,
                name: pack.name ?? Tr("表情包"),
                icon: pack.icon ?? stickers.first ?? "😀",
                count: stickers.count,
                category: "server",
                stickers: stickers
            )
        })

        return result
    }

    private var installedPacks: [StickerStorePack] {
        allPacks.filter { isInstalled($0.id) }
    }

    private var storePacks: [StickerStorePack] {
        let query = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        return allPacks.filter { pack in
            guard !isInstalled(pack.id) else { return false }
            guard category == "all" || pack.category == category else { return false }
            guard query.isEmpty
                    || pack.name.localizedCaseInsensitiveContains(query)
                    || pack.category.localizedCaseInsensitiveContains(query)
            else { return false }
            return true
        }
    }

    private func isInstalled(_ id: String) -> Bool {
        if BuiltinPacks.all.contains(where: { $0.id == id }) {
            return builtinIds.contains(id)
        }
        if catalog.packs.contains(where: { $0.id == id }) {
            return remoteIds.contains(id)
        }
        return mineServer.packList.contains { $0.id == id }
    }

    private func toggle(_ pack: StickerStorePack) {
        if BuiltinPacks.all.contains(where: { $0.id == pack.id }) {
            if builtinIds.contains(pack.id) {
                StickerLib.remove(pack.id)
            } else {
                StickerLib.add(pack.id)
            }
            builtinIds = StickerLib.ids
            return
        }

        if catalog.packs.contains(where: { $0.id == pack.id }) {
            if remoteIds.contains(pack.id) {
                StickerLib.removeRemote(pack.id)
            } else {
                StickerLib.addRemote(pack.id)
            }
            remoteIds = StickerLib.remoteIds
            return
        }

        guard !busyPackIds.contains(pack.id) else { return }
        busyPackIds.insert(pack.id)
        Task {
            defer { busyPackIds.remove(pack.id) }
            if mineServer.packList.contains(where: { $0.id == pack.id }) {
                await API.shared.removeStickerPack(pack.id)
            } else {
                await API.shared.addStickerPack(pack.id)
            }
            await load()
        }
    }

    private func load() async {
        defer { loading = false }
        if let response = try? await API.shared.stickerShop() {
            serverShop = response.shop.filter { !($0.id ?? "").isEmpty }
            mineServer = response.mine
        }
        await StickerCatalog.shared.loadIfNeeded()
        builtinIds = StickerLib.ids
        remoteIds = StickerLib.remoteIds
    }

    private func addSingle(_ image: UIImage) {
        Task {
            guard let url = try? await API.shared.upload(image: image) else {
                app.show(Tr("上传失败，再试一次"))
                return
            }
            _ = await API.shared.addSingleSticker(url)
            await load()
        }
    }

    private func removeSingle(_ sticker: String) {
        let previous = mineServer
        var optimistic = mineServer
        optimistic.singles = mineServer.singleList.filter { $0 != sticker }
        optimistic.recent = mineServer.recentList.filter { $0 != sticker }
        mineServer = optimistic

        Task {
            guard await API.shared.removeSingleSticker(sticker) else {
                mineServer = previous
                app.show(Tr("删除失败，再试一次"))
                return
            }
            await load()
        }
    }
}

struct StickerView: View {
    var body: some View {
        StickerStore()
    }
}

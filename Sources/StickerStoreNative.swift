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
            .font(.system(size: 30))
            .shadow(color: .black.opacity(0.08), radius: 1, y: 1)
            .minimumScaleFactor(0.65)
    }
}

struct StickerStore: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var catalog = StickerCatalog.shared
    @ObservedObject private var downloader = StickerPackDownloader.shared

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
    @State private var storeMode = 0

    var body: some View {
        NavigationStack {
            List {
                stickerHero
                    .listRowInsets(EdgeInsets(top: 6, leading: 16,
                                              bottom: 4, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                stickerModePicker
                    .listRowInsets(EdgeInsets(top: 2, leading: 16,
                                              bottom: 4, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                if storeMode == 0 {
                    myPacksSection
                    singleStickersSection
                } else {
                    stickerCategoryRail
                        .listRowInsets(EdgeInsets(top: 0, leading: 0,
                                                  bottom: 2, trailing: 0))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    storeSection
                }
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

    private var stickerHero: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(hex: 0x103E36),
                    Color(hex: 0x155F50),
                    Color(hex: 0x279C7D)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [Color.white.opacity(0.17), Color.clear],
                center: UnitPoint(x: 0.78, y: 0.18),
                startRadius: 0,
                endRadius: 170
            )

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(Tr("表情，让表达更有温度"))
                        .font(pf(21, .bold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(Tr("收藏成组表情，系统 Emoji 保持原样"))
                        .font(pf(12, .medium))
                        .foregroundStyle(.white.opacity(0.76))
                        .lineLimit(2)

                    Button {
                        addingPhoto = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "plus")
                                .font(.system(size: 10.5, weight: .bold))
                            Text(Tr("创建单个表情"))
                                .font(pf(12.5, .semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 33)
                        .background(.white.opacity(0.13), in: Capsule())
                        .overlay {
                            Capsule()
                                .stroke(.white.opacity(0.18), lineWidth: 0.6)
                        }
                    }
                    .buttonStyle(.plain)
                }

                Spacer(minLength: 0)

                ZStack {
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .fill(.white.opacity(0.10))
                        .frame(width: 86, height: 86)
                        .rotationEffect(.degrees(-7))
                        .offset(x: -5, y: 4)

                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .fill(.white.opacity(0.16))
                        .frame(width: 86, height: 86)
                        .rotationEffect(.degrees(5))
                        .offset(x: 5, y: -2)

                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(.white.opacity(0.94))
                        .frame(width: 84, height: 84)

                    stickerAsset(heroSticker)
                        .frame(width: 70, height: 70)

                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(.white.opacity(0.45), lineWidth: 0.8)
                        .frame(width: 84, height: 84)
                }
                .frame(width: 104, height: 104)
                .shadow(color: .black.opacity(0.20), radius: 12, y: 7)
            }
            .padding(.horizontal, 18)
        }
        .frame(height: 164)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(.white.opacity(0.14), lineWidth: 0.8)
        }
        .shadow(color: Color(hex: 0x0B3B31).opacity(0.24),
                radius: 15, y: 8)
    }

    private var heroSticker: String {
        installedPacks.flatMap(\.stickers).first
            ?? storePacks.flatMap(\.stickers).first
            ?? "😀"
    }

    private var stickerModePicker: some View {
        Picker("", selection: $storeMode) {
            Text(Tr("我的表情")).tag(0)
            Text(Tr("发现表情")).tag(1)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(Tr("表情商店分区"))
    }

    private var stickerCategoryRail: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                stickerCategoryChip("all", title: Tr("全部"))
                stickerCategoryChip("builtin", title: Tr("内置"))
                if !serverShop.isEmpty {
                    stickerCategoryChip("server", title: Tr("线上"))
                }
                ForEach(catalog.categories) { item in
                    stickerCategoryChip(item.id, title: item.name)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private func stickerCategoryChip(_ value: String,
                                     title: String) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.16)) {
                category = value
            }
            UISelectionFeedbackGenerator().selectionChanged()
        } label: {
            Text(title)
                .font(pf(12.5, .semibold))
                .foregroundStyle(category == value ? .white : C.label)
                .padding(.horizontal, 13)
                .frame(height: 33)
                .background(
                    category == value ? C.green : C.cardBg,
                    in: Capsule(style: .continuous)
                )
                .overlay {
                    Capsule(style: .continuous)
                        .stroke(category == value
                                ? Color.white.opacity(0.18)
                                : C.hairline.opacity(0.76),
                                lineWidth: 0.55)
                }
        }
        .buttonStyle(.plain)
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
                                .frame(height: 58)
                                .background(
                                    C.cardBg,
                                    in: RoundedRectangle(cornerRadius: 13,
                                                         style: .continuous)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: 13,
                                                     style: .continuous)
                                        .stroke(C.hairline.opacity(0.72),
                                                lineWidth: 0.5)
                                }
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
                Label(Tr("从相册添加一个表情"),
                      systemImage: "photo.badge.plus")
                    .font(pf(14.5, .medium))
                    .foregroundStyle(C.green)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .frame(height: 42)
                    .background(
                        C.green.opacity(0.08),
                        in: RoundedRectangle(cornerRadius: 12,
                                             style: .continuous)
                    )
            }
            .buttonStyle(.plain)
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

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ],
                spacing: 12
            ) {
                ForEach(storePacks) { pack in
                    storePackCard(pack)
                }
            }
            .padding(.vertical, 4)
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

    private func storePackCard(_ pack: StickerStorePack) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                preview = pack
            } label: {
                ZStack {
                    LinearGradient(
                        colors: [
                            packAccent(pack).opacity(0.20),
                            packAccent(pack).opacity(0.055)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    HStack(spacing: -7) {
                        ForEach(
                            Array(pack.stickers.prefix(3).enumerated()),
                            id: \.offset
                        ) { index, sticker in
                            stickerAsset(sticker)
                                .frame(width: 38, height: 38)
                                .padding(5)
                                .background(.white.opacity(0.92),
                                            in: RoundedRectangle(
                                                cornerRadius: 12,
                                                style: .continuous
                                            ))
                                .shadow(color: .black.opacity(0.10),
                                        radius: 4, y: 2)
                                .rotationEffect(.degrees(
                                    Double(index - 1) * 5
                                ))
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 104)
                .clipShape(
                    UnevenRoundedRectangle(
                        topLeadingRadius: 17,
                        bottomLeadingRadius: 0,
                        bottomTrailingRadius: 0,
                        topTrailingRadius: 17,
                        style: .continuous
                    )
                )
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(pack.name)
                        .font(pf(14.5, .semibold))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text("\(pack.count) " + Tr("个表情"))
                        .font(pf(10.8))
                        .foregroundStyle(C.subLabel)
                }

                Spacer(minLength: 0)

                if busyPackIds.contains(pack.id) {
                    let value = downloader.progress[pack.id] ?? 0
                    Text(value > 0 ? "\(Int(value * 100))%" : "…")
                        .font(pf(8.5, .semibold))
                        .foregroundStyle(C.green)
                        .frame(width: 32, height: 30)
                        .background(C.green.opacity(0.10), in: Capsule())
                        .accessibilityLabel(Tr("正在下载…"))
                } else {
                    Button {
                        toggle(pack)
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 11.5, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(C.green, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("添加"))
                }
            }
            .padding(.horizontal, 11)
            .frame(height: 58)
        }
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .stroke(C.hairline.opacity(0.76), lineWidth: 0.55)
        }
        .shadow(color: .black.opacity(0.055), radius: 7, y: 3)
        .contentShape(RoundedRectangle(cornerRadius: 17,
                                       style: .continuous))
    }

    private func packAccent(_ pack: StickerStorePack) -> Color {
        let palette: [Color] = [
            Color(hex: 0x42B98A),
            Color(hex: 0x4D8FF7),
            Color(hex: 0xE46D9C),
            Color(hex: 0xD99A3D),
            Color(hex: 0x8A73E8)
        ]
        let seed = pack.id.unicodeScalars.reduce(0) {
            ($0 &* 31 &+ Int($1.value)) & 0x7fffffff
        }
        return palette[seed % palette.count]
    }

    private func packRow(_ pack: StickerStorePack) -> some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(C.controlSurface)
                stickerAsset(pack.icon)
                    .padding(7)
            }
            .frame(width: 48, height: 48)
            .overlay {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(C.hairline.opacity(0.72), lineWidth: 0.5)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(pack.name)
                    .font(pf(15.5, .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text("\(pack.count) " + Tr("个表情"))
                    .font(pf(11.5))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.system(size: 10.5, weight: .semibold))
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
                        ZStack {
                            RoundedRectangle(cornerRadius: 17,
                                             style: .continuous)
                                .fill(C.controlSurface)
                            stickerAsset(pack.icon)
                                .padding(9)
                        }
                        .frame(width: 68, height: 68)
                        .overlay {
                            RoundedRectangle(cornerRadius: 17,
                                             style: .continuous)
                                .stroke(C.hairline.opacity(0.74),
                                        lineWidth: 0.55)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(pack.name)
                                .font(pf(18, .semibold))
                            Text("\(pack.count) " + Tr("个表情")
                                 + " · " + Tr("收录完整表情"))
                                .font(pf(12))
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
                                .frame(height: 68)
                                .background(
                                    C.cardBg,
                                    in: RoundedRectangle(cornerRadius: 14,
                                                         style: .continuous)
                                )
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14,
                                                     style: .continuous)
                                        .stroke(C.hairline.opacity(0.68),
                                                lineWidth: 0.5)
                                }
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
                        .font(pf(15, .semibold))
                        .foregroundStyle(installed ? C.red : .white)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .frame(height: 44)
                        .background(
                            installed ? C.controlSurface : C.green,
                            in: RoundedRectangle(cornerRadius: 12,
                                                 style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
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
                remoteIds = StickerLib.remoteIds
            } else {
                guard !busyPackIds.contains(pack.id) else { return }
                guard let remote = catalog.packs.first(where: { $0.id == pack.id }) else {
                    return
                }
                busyPackIds.insert(pack.id)
                Task {
                    let ok = await downloader.download(pack: remote) { _ in }
                    busyPackIds.remove(pack.id)
                    if ok {
                        StickerLib.addRemote(pack.id)
                        remoteIds = StickerLib.remoteIds
                        app.show(Tr("表情包已下载"))
                    } else {
                        app.show(Tr("表情包下载失败，请重试"))
                    }
                }
            }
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
        /* IPA 里已经带了精选表情包。先把它们同步装进界面，网络只负责补
           线上商店和“我的表情”，不能因为服务器慢就让商店一直空白。 */
        StickerCatalog.shared.loadBundledIfNeeded()
        builtinIds = StickerLib.ids
        remoteIds = StickerLib.remoteIds
        loading = false

        async let serverResponse: (shop: [StickerPack], mine: StickerMine)? =
            try? await API.shared.stickerShop()
        await StickerCatalog.shared.loadIfNeeded()
        if let response = await serverResponse {
            serverShop = response.shop.filter { !($0.id ?? "").isEmpty }
            mineServer = response.mine
        }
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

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
        StickerThumb(url: value, fillsFrame: true)
    } else {
        Text(value)
            .font(.system(size: 30))
            .shadow(color: .black.opacity(0.08), radius: 1, y: 1)
            .minimumScaleFactor(0.65)
    }
}

private enum StickerStoreHeaderState: Equatable {
    case collecting
    case connecting
    case refreshing
    case ready
    case offline
    case downloading
    case downloaded
    case failed

    var title: String {
        switch self {
        case .collecting: return Tr("正在收取")
        case .connecting: return Tr("正在连接")
        case .refreshing: return Tr("正在刷新")
        case .ready: return Tr("表情商店")
        case .offline: return Tr("未连接")
        case .downloading: return Tr("正在下载")
        case .downloaded: return Tr("已更新")
        case .failed: return Tr("下载未完成")
        }
    }

    var detail: String {
        switch self {
        case .collecting: return Tr("正在收取已保存的表情目录")
        case .connecting: return Tr("正在连接表情服务")
        case .refreshing: return Tr("正在刷新表情目录")
        case .ready: return Tr("已连接，继续浏览全部表情")
        case .offline: return Tr("未连接，正在使用已保存的完整目录")
        case .downloading: return Tr("正在准备表情，完成后即可离线使用")
        case .downloaded: return Tr("新表情已准备好")
        case .failed: return Tr("部分资源未完成，请检查网络后重试")
        }
    }

    var symbol: String {
        switch self {
        case .collecting: return "tray.and.arrow.down"
        case .connecting: return "link"
        case .refreshing: return "arrow.clockwise"
        case .ready: return "checkmark.circle.fill"
        case .offline: return "wifi.slash"
        case .downloading: return "arrow.down.circle"
        case .downloaded: return "checkmark.circle"
        case .failed: return "exclamationmark.arrow.triangle.2.circlepath"
        }
    }

    var isWorking: Bool {
        switch self {
        case .collecting, .connecting, .refreshing, .downloading:
            return true
        case .ready, .offline, .downloaded, .failed:
            return false
        }
    }
}

struct StickerStore: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var catalog = StickerCatalog.shared
    @ObservedObject private var downloader = StickerPackDownloader.shared

    @State private var mineServer = StickerMine()
    @State private var remoteIds: [String] = StickerLib.remoteIds
    @State private var category = "all"
    @State private var keyword = ""
    @State private var preview: StickerStorePack?
    @State private var addingPhoto = false
    @State private var importingMemoji = false
    @State private var loading = true
    @State private var busyPackIds: Set<String> = []
    @State private var storeMode = 0
    @State private var transientHeader: StickerStoreHeaderState?
    @State private var showsDownloaded = false
    @State private var confirmRemove: String?

    var body: some View {
        NavigationStack {
            List {
                headerStatusRow
                    .listRowInsets(EdgeInsets(top: 2, leading: 16,
                                              bottom: 2, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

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
            .navigationTitle(headerState.title)
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $keyword, prompt: Text(Tr("搜索表情包")))
            .refreshable { await refreshCatalog() }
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
    }

    private var headerState: StickerStoreHeaderState {
        if let transientHeader {
            return transientHeader
        }
        if showsDownloaded {
            return .downloaded
        }
        if !busyPackIds.isEmpty {
            return .downloading
        }
        switch catalog.status {
        case .collecting:
            return .collecting
        case .connecting:
            return .connecting
        case .online:
            return .ready
        case .offline:
            return .offline
        }
    }

    private var headerStatusRow: some View {
        HStack(spacing: 10) {
            Group {
                if headerState.isWorking {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: headerState.symbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(
                            headerState == .offline || headerState == .failed
                                ? C.red
                                : C.green
                        )
                }
            }
            .frame(width: 20, height: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(headerState.title)
                    .font(pf(13.5, .semibold))
                    .foregroundStyle(C.label)
                Text(headerState.detail)
                    .font(pf(11.5))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Button {
                Task { await refreshCatalog() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(C.label.opacity(0.72))
                    .frame(width: 30, height: 30)
                    .background(
                        C.controlSurface,
                        in: Circle()
                    )
            }
            .buttonStyle(.plain)
            .disabled(headerState.isWorking)
            .accessibilityLabel(Tr("刷新表情目录"))
        }
        .padding(.horizontal, 2)
        .frame(minHeight: 42)
        .animation(.easeOut(duration: 0.16), value: headerState)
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

            VStack(spacing: 7) {
                Button {
                    importSystemMemoji()
                } label: {
                    HStack(spacing: 7) {
                        if importingMemoji {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: "face.smiling.inverse")
                        }
                        Text(importingMemoji
                             ? Tr("正在导入拟我表情…")
                             : Tr("导入系统拟我表情"))
                    }
                    .font(systemTextFont(
                        14.5,
                        .medium,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.green)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .frame(height: 42)
                    .background(
                        C.green.opacity(0.08),
                        in: RoundedRectangle(
                            cornerRadius: 12,
                            style: .continuous
                        )
                    )
                }
                .buttonStyle(.plain)
                .disabled(importingMemoji)
                .accessibilityLabel(Tr("导入系统拟我表情"))

                Text(Tr("在系统“信息”里长按拟我表情 → 复制，再回到这里点一次。"))
                    .font(systemTextFont(
                        11.5,
                        .regular,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(C.subLabel)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 2)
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
        .confirmationDialog(
            Tr("删除这个表情？"),
            isPresented: Binding(
                get: { confirmRemove != nil },
                set: { if !$0 { confirmRemove = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(Tr("删除"), role: .destructive) {
                guard let sticker = confirmRemove else { return }
                confirmRemove = nil
                removeSingle(sticker)
            }
            Button(Tr("取消"), role: .cancel) {
                confirmRemove = nil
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
        catalog.packs.map { pack in
            StickerStorePack(
                id: pack.id,
                name: pack.name,
                icon: pack.icon,
                count: pack.files.count,
                category: pack.category,
                stickers: pack.paths
            )
        }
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
        if catalog.packs.contains(where: { $0.id == id }) {
            return remoteIds.contains(id)
        }
        return mineServer.packList.contains { $0.id == id }
    }

    private func toggle(_ pack: StickerStorePack) {
        if catalog.packs.contains(where: { $0.id == pack.id }) {
            if remoteIds.contains(pack.id) {
                StickerLib.removeRemote(pack.id)
                remoteIds = StickerLib.remoteIds
            } else {
                guard !busyPackIds.contains(pack.id) else { return }
                guard let remote = catalog.packs.first(where: { $0.id == pack.id }) else {
                    return
                }
                transientHeader = nil
                busyPackIds.insert(pack.id)
                Task {
                    let ok = await downloader.download(pack: remote) { _ in }
                    busyPackIds.remove(pack.id)
                    if ok {
                        StickerLib.addRemote(pack.id)
                        remoteIds = StickerLib.remoteIds
                        transientHeader = nil
                        showsDownloaded = true
                        app.show(Tr("表情包已下载"))
                        try? await Task.sleep(nanoseconds: 1_800_000_000)
                        showsDownloaded = false
                    } else {
                        transientHeader = .failed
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
        transientHeader = nil
        remoteIds = StickerLib.remoteIds
        loading = false

        await StickerCatalog.shared.loadIfNeeded()
        if let response = try? await API.shared.stickerShop() {
            mineServer = response.mine
        }
        remoteIds = StickerLib.remoteIds
    }

    private func refreshCatalog() async {
        transientHeader = .refreshing
        showsDownloaded = false
        await StickerCatalog.shared.refresh()
        transientHeader = nil
    }

    private func addSingle(_ image: UIImage) {
        Task {
            _ = await saveSingleImage(image, preserveAlpha: false)
        }
    }

    private func importSystemMemoji() {
        guard !importingMemoji else { return }
        guard let image = UIPasteboard.general.image else {
            app.show(Tr("请先在系统“信息”里复制拟我表情"))
            return
        }
        importingMemoji = true
        Task {
            let ok = await saveSingleImage(image, preserveAlpha: true)
            importingMemoji = false
            if ok {
                app.show(Tr("已导入系统拟我表情"))
            }
        }
    }

    private func saveSingleImage(
        _ image: UIImage,
        preserveAlpha: Bool
    ) async -> Bool {
        let url: String?
        if preserveAlpha {
            url = try? await uploadTransparentStickerPNG(image)
        } else {
            url = try? await API.shared.upload(image: image)
        }
        guard let url, !url.isEmpty else {
            app.show(Tr("上传失败，再试一次"))
            return false
        }
        _ = await API.shared.addSingleSticker(url)
        await load()
        return true
    }

    private func uploadTransparentStickerPNG(
        _ image: UIImage
    ) async throws -> String {
        guard let data = stickerPNGData(image) else {
            throw APIError.message(Tr("图片处理失败"))
        }
        let bases = [API.mediaUploadBase, API.publicIngressBase]
        var lastError: Error = APIError.message(
            Tr("上传失败，再试一次")
        )
        for base in bases {
            guard let url = URL(string: base + "/api/upload/raw") else {
                continue
            }
            var req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.timeoutInterval = 60
            req.setValue(
                "Bearer \(API.shared.token)",
                forHTTPHeaderField: "Authorization"
            )
            req.setValue("image/png", forHTTPHeaderField: "Content-Type")
            req.setValue("1", forHTTPHeaderField: "x-chris-compressed")
            do {
                let (responseData, response) = try await API.shared.session.upload(
                    for: req,
                    from: data
                )
                guard let http = response as? HTTPURLResponse,
                      (200...299).contains(http.statusCode) else {
                    throw APIError.message(Tr("上传失败，再试一次"))
                }
                guard let root = try JSONSerialization.jsonObject(
                    with: responseData
                ) as? [String: Any] else {
                    throw APIError.message(Tr("上传返回异常"))
                }
                let payload = (root["data"] as? [String: Any]) ?? root
                guard let path = payload["url"] as? String,
                      !path.isEmpty else {
                    throw APIError.message(Tr("上传返回异常"))
                }
                return path
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    private func stickerPNGData(_ image: UIImage) -> Data? {
        let maximum = max(image.size.width, image.size.height)
        guard maximum > 1024 else { return image.pngData() }
        let scale = 1024 / maximum
        let target = CGSize(
            width: max(1, floor(image.size.width * scale)),
            height: max(1, floor(image.size.height * scale))
        )
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = 1
        return UIGraphicsImageRenderer(
            size: target,
            format: format
        ).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }.pngData()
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

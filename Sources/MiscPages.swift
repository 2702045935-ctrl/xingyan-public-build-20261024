import Foundation
import SwiftUI
import XingyanMusicFeature
import XingyanVideoFeature

private struct FavoriteDateGroup: Identifiable {
    let title: String
    let items: [API.FavoriteItem]
    var id: String { title }
}

private struct FavoriteDisplaySnapshot {
    var shown: [API.FavoriteItem] = []
    var pinned: [API.FavoriteItem] = []
    var groups: [FavoriteDateGroup] = []
}

struct FavoritesView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var items: [API.FavoriteItem] = []
    @State private var pendingNotes: [API.FavoriteItem] = []
    @State private var deletedFavoriteIds: Set<String> = []
    @State private var loading = true
    @State private var viewerPaths: [String] = []
    @State private var viewerIndex: Int?

    @State private var q = ""
    @State private var kindFilter = "all"
    @State private var display = FavoriteDisplaySnapshot()
    @State private var searchTask: Task<Void, Never>?
    @State private var displayGeneration = 0

    @State private var showCompose = false

    @State private var noteDetail: API.FavoriteItem? = nil

    @State private var showAddMenu = false
    @State private var showTakePhoto = false
    @State private var showPickPhoto = false
    @State private var savingImage = false

    @State private var forward: [ForwardItem] = []
    @State private var showForward = false
    @State private var favoriteFilePreview: FilePreviewData?
    @State private var remoteFavoriteFilePreview: RemoteFilePreviewData?

    private func favoriteDateGroup(_ item: API.FavoriteItem) -> String {
        guard let date = TimeFmt.date(item.at) else { return Tr("更早") }
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return Tr("今天") }
        if calendar.isDateInYesterday(date) { return Tr("昨天") }
        let days = calendar.dateComponents([.day],
                                           from: calendar.startOfDay(for: date),
                                           to: calendar.startOfDay(for: Date())).day ?? 99
        return days < 7 ? Tr("过去 7 天") : Tr("更早")
    }

    private func favoriteRow(_ item: API.FavoriteItem) -> some View {
        let originalKind = item.kind ?? "text"
        let fileFavorite = isFileFavorite(item)
        let kind = fileFavorite ? "file" : originalKind
        let content = item.content ?? ""
        let title = (item.title ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let heading: String = {
            if kind == "images" { return Tr("图片") + " " + String(countImages(item)) }
            if kind == "file", let f = fileInfo(item) { return f.name }
            if !title.isEmpty { return title }
            let first = content.components(separatedBy: "\n").first ?? content
            return first.isEmpty ? Tr("收藏") : String(first.prefix(40))
        }()
        let preview: String = {
            if kind == "file", let f = fileInfo(item), f.bytes > 0 {
                return ByteCountFormatter.string(fromByteCount: Int64(f.bytes), countStyle: .file)
            }
            if kind == "images" { return Tr("图片与视频") }
            return previewText(content, excluding: title)
        }()

        let dateText = TimeFmt.listApple(item.at)

        return Button {
            openFavorite(item)
        } label: {
            HStack(alignment: .top, spacing: 12) {
                if let thumb = thumbOf(item) {
                    RemoteImage(path: thumb)
                        .frame(width: 46, height: 46)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    Image(systemName: iconName(kind))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 36, height: 36)
                        .background(Color.accentColor.opacity(0.10),
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }

                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        if item.pinned == true {
                            Image(systemName: "pin.fill")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        Text(heading)
                            .font(.headline)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                        if !dateText.isEmpty {
                            Text(dateText)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    if !preview.isEmpty {
                        Text(preview)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    if let from = item.fromName ?? item.from, !from.isEmpty {
                        Label(from, systemImage: "person.crop.circle")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var favoriteListContent: some View {
        if loading {
            HStack {
                Spacer()
                ProgressView()
                Spacer()
            }
            .padding(.vertical, 28)
        } else if display.shown.isEmpty {
            VStack(spacing: 9) {
                Image(systemName: "tray")
                    .font(.system(size: 30))
                    .foregroundStyle(.secondary)
                Text(Tr("暂无备忘录"))
                    .font(.headline)
                Text(Tr("聊天里收藏的内容和你写的备忘录会出现在这里"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 36)
        } else {
            if !display.pinned.isEmpty {
                Section {
                    ForEach(display.pinned) { item in
                        favoriteListRow(item)
                    }
                } header: {
                    Label(Tr("已置顶"), systemImage: "pin.fill")
                }
            }
            if !display.groups.isEmpty {
                ForEach(display.groups) { group in
                    Section {
                        ForEach(group.items) { item in
                            favoriteListRow(item)
                        }
                    } header: {
                        Text(group.title)
                    }
                }
            }
        }
    }

    private func favoriteListRow(_ item: API.FavoriteItem) -> some View {
        favoriteRow(item)
            .favoriteActions(item,
                             remove: removeFavorite,
                             pin: togglePinned,
                             forward: { selected in
                                 forward = forwardItems(of: selected)
                                 showForward = true
                             })
    }

    var body: some View {
        List {
            favoriteListContent
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("备忘录"))
        .navigationBarTitleDisplayMode(.large)
        .searchable(text: $q, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: Text(Tr("搜索")))
        .refreshable { await load() }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Picker(Tr("筛选"), selection: $kindFilter) {
                        Text(Tr("全部")).tag("all")
                        Text(Tr("图片与视频")).tag("image")
                        Text(Tr("文字与笔记")).tag("text")
                    }
                } label: {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showAddMenu = true } label: {
                    if savingImage {
                        ProgressView()
                    } else {
                        Image(systemName: "square.and.pencil")
                    }
                }
                .disabled(savingImage)
            }
        }
        .hidesTabBar()
        .task { await load() }
        .onChange(of: q) { _ in
            refreshDisplay(debounced: true)
        }
        .onChange(of: kindFilter) { _ in
            refreshDisplay(debounced: false)
        }
        .onChange(of: items) { _ in
            refreshDisplay(debounced: false)
        }
        .onChange(of: pendingNotes) { _ in
            refreshDisplay(debounced: false)
        }
        .onDisappear {
            searchTask?.cancel()
            searchTask = nil
        }

        .sheet(isPresented: $showCompose) {
            FavoriteNoteComposeSheet { body, title, editing in
                if !editing {
                    pendingNotes.insert(API.FavoriteItem(
                        id: "local-" + UUID().uuidString,
                        kind: "text",
                        content: body,
                        title: title,
                        from: "",
                        at: ISO8601DateFormatter().string(from: Date()),
                        pinned: false,
                        updatedAt: nil,
                        createdAt: nil,
                        chatId: nil,
                        fromName: nil
                    ), at: 0)
                }
                Task {
                    if !editing { try? await Task.sleep(nanoseconds: 350_000_000) }
                    await load()
                }
            }
                .environmentObject(app)
        }

        .confirmationDialog(Tr("添加备忘录"), isPresented: $showAddMenu, titleVisibility: .hidden) {
            Button(Tr("写笔记")) { showCompose = true }
            Button(Tr("拍照")) { showTakePhoto = true }
            Button(Tr("从相册选择")) { showPickPhoto = true }
            Button(Tr("取消"), role: .cancel) { }
        }
        .fullScreenCover(isPresented: $showTakePhoto) {
            CameraPicker { img in saveImage(img) }
        }
        .sheet(isPresented: $showPickPhoto) {
            PhotoPicker { img in saveImage(img) }
        }

        .sheet(isPresented: Binding(get: { noteDetail != nil },
                                    set: { if !$0 { noteDetail = nil } })) {
            if let it = noteDetail {
                FavoriteNoteDetailSheet(id: it.id,
                                        content: it.content ?? "",
                                        createdAt: it.at ?? "",
                                        pinned: it.pinned == true) {
                    Task { await load() }
                }
                .environmentObject(app)
            }
        }

        .sheet(isPresented: $showForward) {
            ForwardPickerView(items: forward) { }
                .environmentObject(app)
        }
        .fullScreenCover(item: $favoriteFilePreview) { f in
            FilePreviewSheet(name: f.name, local: f.local)
        }
        .fullScreenCover(item: $remoteFavoriteFilePreview) { f in
            RemoteFilePreviewSheet(item: f)
                .environmentObject(app)
        }
        .overlay {
            if let i = viewerIndex, !viewerPaths.isEmpty {

                PhotoPager(paths: viewerPaths, startIndex: i, showActions: true) { viewerIndex = nil }
            }
        }
    }

    private func openPhoto(_ path: String) {
        let all = items.filter { ($0.kind ?? "") == "image" }
            .compactMap(\.content)
        guard !all.isEmpty else { return }
        viewerPaths = all
        viewerIndex = all.firstIndex(of: path) ?? 0
    }

    private func openFavorite(_ item: API.FavoriteItem) {
        let kind = item.kind ?? "text"
        if isFileFavorite(item) {
            openFavoriteFile(item)
        } else if kind == "text" || kind == "transfer" {
            noteDetail = item
        } else if kind == "file" {
            openFavoriteFile(item)
        } else if let thumb = thumbOf(item) {
            openPhoto(thumb)
        }
    }

    private func iconName(_ kind: String) -> String {
        switch kind {
        case "file": return "doc.fill"
        case "image", "images", "video", "livephoto": return "photo.on.rectangle.angled"
        case "transfer": return "yensign.circle.fill"
        default: return "note.text"
        }
    }

    private func togglePinned(_ item: API.FavoriteItem) {
        let id = item.id
        let on = item.pinned != true
        if let index = items.firstIndex(where: { $0.id == id }) {
            items[index].pinned = on
            refreshDisplay(debounced: false)
        }
        Task {
            let ok = await API.shared.updateFavorite(id: id, pinned: on)
            if !ok {
                await MainActor.run {
                    if let index = items.firstIndex(where: { $0.id == id }) {
                        items[index].pinned = !on
                        refreshDisplay(debounced: false)
                    }
                    app.show(Tr("置顶状态没有保存"))
                }
            }
        }
    }

    private func forwardItems(of item: API.FavoriteItem) -> [ForwardItem] {
        let kind = item.kind ?? "text"
        let content = item.content ?? ""
        switch kind {
        case "image":
            return [ForwardItem(kind: "image", content: content)]
        case "images":
            return [ForwardItem(kind: "images", content: content)]
        case "video":
            return [ForwardItem(kind: "video", content: content)]
        case "livephoto":
            return [ForwardItem(kind: "livephoto", content: content)]
        case "transfer":
            return [ForwardItem(kind: "text", content: content)]
        case "file":
            return [ForwardItem(kind: "file", content: content)]
        default:

            let hasPic = content.components(separatedBy: "\n").contains { $0.hasPrefix("[图]") }
            return [ForwardItem(kind: hasPic ? "note" : "text", content: content)]
        }
    }

    private func thumbOf(_ item: API.FavoriteItem) -> String? {
        let kind = item.kind ?? "text"
        let content = item.content ?? ""
        if kind == "image" { return content.isEmpty ? nil : content }
        if kind == "images" {
            guard let d = content.data(using: .utf8),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
                  let paths = o["paths"] as? [String],
                  let first = paths.first, !first.isEmpty else { return nil }
            return first
        }
        return nil
    }

    private func countImages(_ item: API.FavoriteItem) -> Int {
        let content = item.content ?? ""
        guard let d = content.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let paths = o["paths"] as? [String] else { return 0 }
        return paths.count
    }

    private func fileInfo(_ item: API.FavoriteItem) -> (name: String, url: String, bytes: Int)? {
        let content = item.content ?? ""
        guard let d = content.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let url = o["url"] as? String, !url.isEmpty else { return nil }
        let title = item.title ?? ""
        let name = (o["name"] as? String) ?? (title.isEmpty ? "文件" : title)
        let bytes = (o["bytes"] as? Int) ?? 0
        return (name, url, bytes)
    }

    private func isFileFavorite(_ item: API.FavoriteItem) -> Bool {
        guard fileInfo(item) != nil else { return false }
        if (item.kind ?? "") == "file" { return true }
        guard (item.kind ?? "text") == "text",
              let data = (item.content ?? "").data(using: .utf8),
              let object = (try? JSONSerialization.jsonObject(with: data))
                as? [String: Any] else { return false }
        return object["name"] != nil
            || object["bytes"] != nil
            || object["mime"] != nil
    }

    private func openFavoriteFile(_ item: API.FavoriteItem) {
        guard let f = fileInfo(item) else {
            app.show(Tr("这个文件找不到了"))
            return
        }
        let name = MyFilesPickerView.previewName(f.name, path: f.url)
        if let local = RemoteFileCache.localFile(path: f.url, preferredName: name) {
            favoriteFilePreview = FilePreviewData(name: local.name, local: local.local)
            return
        }
        remoteFavoriteFilePreview = RemoteFilePreviewData(
            name: name,
            path: f.url,
            bytes: f.bytes,
            favoriteFrom: "收藏文件"
        )
    }

    private func load() async {
        let fresh = await API.shared.favorites().filter {
            !deletedFavoriteIds.contains($0.id)
        }
        pendingNotes.removeAll { pending in
            return fresh.contains { item in
                (item.kind ?? "") == (pending.kind ?? "")
                    && (item.content ?? "") == (pending.content ?? "")
            }
        }
        items = fresh
        loading = false
        refreshDisplay(debounced: false)
    }

    private func removeFavorite(_ id: String) {
        deletedFavoriteIds.insert(id)
        items.removeAll { $0.id == id }
        refreshDisplay(debounced: false)
        Task {
            if let error = await API.shared.deleteFavorite(id) {
                await MainActor.run {
                    deletedFavoriteIds.remove(id)
                    app.show(error)
                }
                await load()
            }
        }
    }

    private func saveImage(_ img: UIImage) {
        savingImage = true
        Task {
            do {
                let url = try await API.shared.upload(image: img)
                let ok = await API.shared.addFavorite(kind: "image", content: url,
                                                      title: Tr("图片"), from: "")
                await MainActor.run { app.show(ok ? Tr("已收藏这张图片") : Tr("收藏失败")) }
                if ok { await load() }
            } catch {
                await MainActor.run { app.show((error as? APIError)?.errorDescription ?? Tr("上传失败")) }
            }
            savingImage = false
        }
    }

    private func refreshDisplay(debounced: Bool) {
        searchTask?.cancel()
        displayGeneration &+= 1
        let generation = displayGeneration
        let query = q.trimmingCharacters(in: .whitespacesAndNewlines)
        let filter = kindFilter
        let source = pendingNotes + items

        func snapshot() -> FavoriteDisplaySnapshot {
            let key = query.lowercased()
            let filtered = source.filter { item in
                let kind = item.kind ?? "text"
                let isPicture = ["image", "images", "video", "livephoto"]
                    .contains(kind)
                if filter == "image" && !isPicture { return false }
                if filter == "text" && isPicture { return false }
                guard !key.isEmpty else { return true }

                let content = item.content ?? ""
                let title = item.title ?? ""
                let from = item.fromName ?? item.from ?? ""
                if content.lowercased().contains(key)
                    || title.lowercased().contains(key)
                    || from.lowercased().contains(key) {
                    return true
                }
                let typeWords: [String] = isPicture
                    ? [Tr("图片"), Tr("视频"), Tr("照片")]
                    : (kind == "transfer"
                        ? [Tr("转账")]
                        : [Tr("文字"), Tr("笔记")])
                return typeWords.contains {
                    $0.lowercased().contains(key)
                }
            }

            let pinned = filtered.filter { $0.pinned == true }
            let regular = filtered.filter { $0.pinned != true }
            var groups: [FavoriteDateGroup] = []
            for item in regular {
                let title = favoriteDateGroup(item)
                if groups.last?.title == title {
                    let previous = groups.removeLast()
                    groups.append(FavoriteDateGroup(
                        title: title,
                        items: previous.items + [item]
                    ))
                } else {
                    groups.append(FavoriteDateGroup(
                        title: title,
                        items: [item]
                    ))
                }
            }
            return FavoriteDisplaySnapshot(
                shown: filtered,
                pinned: pinned,
                groups: groups
            )
        }

        if debounced {
            searchTask = Task { @MainActor in
                try? await Task.sleep(nanoseconds: 120_000_000)
                guard !Task.isCancelled,
                      generation == displayGeneration else { return }
                display = snapshot()
            }
        } else {
            display = snapshot()
        }
    }

    private func previewText(_ s: String, excluding heading: String = "") -> String {
        var out: [String] = []
        for line in s.components(separatedBy: "\n") {
            if line.hasPrefix("[图]") { out.append(Tr("［图片］")); continue }
            if out.isEmpty, line.trimmingCharacters(in: .whitespacesAndNewlines) == heading {
                continue
            }
            out.append(line)
        }
        return out.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

private extension View {
    func favoriteActions(_ item: API.FavoriteItem,
                         remove: @escaping (String) -> Void,
                         pin: @escaping (API.FavoriteItem) -> Void,
                         forward: @escaping (API.FavoriteItem) -> Void) -> some View {
        Group {
            if !item.id.hasPrefix("local-") {
                self
                    .swipeActions(edge: .leading, allowsFullSwipe: false) {
                        Button {
                            pin(item)
                        } label: {
                            Label(item.pinned == true
                                  ? Tr("取消置顶") : Tr("置顶"),
                                  systemImage: item.pinned == true
                                  ? "pin.slash.fill" : "pin.fill")
                        }
                        .tint(C.green)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            remove(item.id)
                        } label: {
                            Label(Tr("删除"), systemImage: "trash.fill")
                        }
                    }
            } else {
                self
            }
        }
        .contextMenu {
            if !item.id.hasPrefix("local-") {
                Button {
                    forward(item)
                } label: {
                    Label(Tr("转发给朋友"), systemImage: "arrowshape.turn.up.right")
                }
                Button {
                    pin(item)
                } label: {
                    Label(item.pinned == true ? Tr("取消置顶") : Tr("置顶"),
                          systemImage: item.pinned == true ? "pin.slash" : "pin")
                }
                Button(role: .destructive) {
                    remove(item.id)
                } label: {
                    Label(Tr("删除"), systemImage: "trash")
                }
            }
        }
    }
}

struct StickerViewOld: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var shop: [StickerPack] = []
    @State private var mine = StickerMine()

    @State private var installedIds: [String] = StickerLib.ids
    @State private var openPackId: String?
    @State private var addingPhoto = false
    @State private var loading = true

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("表情"), back: { dismiss() })

            ScrollView {
                VStack(spacing: 0) {

                    sectionTitle(Tr("我的表情"))

                    if !mine.recentList.isEmpty {
                        packRow(icon: "🕘", name: Tr("最近使用"), count: mine.recentList.count)
                            .opacity(0.9)
                        HairLine(inset: 56)
                    }

                    if mine.packList.isEmpty && mine.singleList.isEmpty {
                        Text(Tr("还没有添加表情，去下面的「表情商店」加几个"))
                            .font(pf(13.5))
                            .foregroundColor(C.subLabel)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 18)
                            .background(C.cardBg)
                    }

                    ForEach(mine.packList, id: \.self) { p in
                        Button { openPackId = p.id } label: {
                            packRow(icon: p.icon ?? "😀", name: p.name ?? "表情包",
                                    count: (p.stickers ?? []).count)
                        }
                        .buttonStyle(.plain)
                        HairLine(inset: 56)
                    }

                    ForEach(mineBuiltin, id: \.id) { p in
                        builtinRow(p, added: true)
                        HairLine(inset: 56)
                    }

                    VStack(alignment: .leading, spacing: 0) {
                        HStack {
                            Text(Tr("添加的单个表情"))
                                .font(pf(15)).foregroundColor(C.label)
                            Spacer()
                            Button { addingPhoto = true } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "plus")
                                    Text(Tr("添加"))
                                }
                                .font(pf(14)).foregroundColor(C.green)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 44)

                        if !mine.singleList.isEmpty {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                                ForEach(mine.singleList, id: \.self) { s in
                                    Button { removeSingle(s) } label: {
                                        Group {
                                            if s.hasPrefix("http") || s.hasPrefix("/uploads") {
                                                RemoteImage(path: s, maxSide: 400)
                                            } else {
                                                Text(s).font(pf(28))
                                            }
                                        }
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 62)
                                        .background(RoundedRectangle(cornerRadius: 8).fill(C.searchBg))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 14)
                        }
                    }
                    .background(C.cardBg)

                    Spacer().frame(height: 14)

                    sectionTitle(Tr("表情商店"))
                    ForEach(shop, id: \.self) { p in
                        VStack(spacing: 0) {
                            HStack(spacing: 12) {
                                Text(p.icon ?? "😀").font(pf(26))
                                    .frame(width: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(p.name ?? Tr("表情包")).font(pf(16)).foregroundColor(C.label)
                                    Text(Lang.isJapanese
                                         ? "\((p.stickers ?? []).count) 個のステッカー"
                                         : (Lang.isEnglish ? "\((p.stickers ?? []).count) stickers"
                                                           : "\((p.stickers ?? []).count) 个表情"))
                                        .font(pf(12.5)).foregroundColor(C.subLabel)
                                }
                                Spacer(minLength: 8)
                                if isAdded(p) {
                                    Button { removePack(p) } label: {
                                        Text(Tr("移除"))
                                            .font(pf(14)).foregroundColor(C.subLabel)
                                            .padding(.horizontal, 12).frame(height: 28)
                                            .background(RoundedRectangle(cornerRadius: 5).fill(C.searchBg))
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    Button { addPack(p) } label: {
                                        Text(Tr("添加"))
                                            .font(pf(14, .medium)).foregroundColor(.white)
                                            .padding(.horizontal, 12).frame(height: 28)
                                            .background(RoundedRectangle(cornerRadius: 5).fill(C.green))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 16)
                            .frame(height: 62)
                            HairLine(inset: 56)
                        }
                        .background(C.cardBg)
                    }

                    ForEach(shopBuiltin, id: \.id) { p in
                        builtinRow(p, added: false)
                    }

                    Spacer().frame(height: 30)
                }
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea(edges: .bottom))
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .ignoresSafeArea(edges: .top)
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .task { await load() }
        .sheet(isPresented: Binding(get: { openPackId != nil },
                                    set: { if !$0 { openPackId = nil } })) {
            if let p = (mine.packList + shop).first(where: { $0.id == openPackId }) {
                packDetail(p)
            }
        }
        .sheet(isPresented: $addingPhoto) {
            PhotoPicker { image in addSingle(image) }
        }
    }

    private func sectionTitle(_ t: String) -> some View {
        HStack {
            Text(t).font(pf(13)).foregroundColor(C.subLabel)
            Spacer()
        }
        .padding(.horizontal, 16)
        .frame(height: 30)
        .background(C.pageBg)
    }

    private var mineBuiltin: [BuiltinPack] {
        installedIds.compactMap { id in BuiltinPacks.all.first(where: { $0.id == id }) }
    }

    private var shopBuiltin: [BuiltinPack] {
        BuiltinPacks.all.filter { !installedIds.contains($0.id) }
    }

    private func builtinRow(_ p: BuiltinPack, added: Bool) -> some View {
        HStack(spacing: 12) {
            Text(p.icon).font(pf(26)).frame(width: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(p.name).font(pf(16)).foregroundColor(C.label)
                Text(Lang.isJapanese
                     ? "\(p.stickers.count) 個のステッカー"
                     : (Lang.isEnglish ? "\(p.stickers.count) stickers" : "\(p.stickers.count) 个表情"))
                    .font(pf(12.5)).foregroundColor(C.subLabel)
            }
            Spacer(minLength: 8)
            Button {
                if added { StickerLib.remove(p.id) } else { StickerLib.add(p.id) }
                installedIds = StickerLib.ids
            } label: {
                Text(added ? Tr("移除") : Tr("添加"))
                    .font(pf(14, added ? .regular : .medium))
                    .foregroundColor(added ? C.subLabel : .white)
                    .padding(.horizontal, 12)
                    .frame(height: 28)
                    .background(RoundedRectangle(cornerRadius: 5).fill(added ? C.searchBg : C.green))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .frame(height: 62)
        .background(C.cardBg)
    }

    private func packRow(icon: String, name: String, count: Int) -> some View {
        HStack(spacing: 12) {
            Text(icon).font(pf(24)).frame(width: 40)
            Text(name).font(pf(16)).foregroundColor(C.label)
            Spacer(minLength: 8)
            Text(Lang.isJapanese
                 ? "\(count) 件"
                 : (Lang.isEnglish ? "\(count) items" : "\(count) 个"))
                .font(pf(13)).foregroundColor(C.subLabel)
            Chevron(size: 9, line: 1.6)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
        .background(C.cardBg)
        .contentShape(Rectangle())
    }

    private func packDetail(_ p: StickerPack) -> some View {
        VStack(spacing: 0) {
            NavBar(title: p.name ?? Tr("表情包"), back: { openPackId = nil })
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach((p.stickers ?? []).indices, id: \.self) { i in
                        let s = (p.stickers ?? [])[i]
                        Group {
                            if s.hasPrefix("http") || s.hasPrefix("/uploads") {
                                RemoteImage(path: s, maxSide: 400)
                            } else {
                                Text(s).font(pf(34))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 72)
                        .background { CardGlassBox(radius: 8) }
                    }
                }
                .padding(16)
            }
            Button {
                removePack(p)
                openPackId = nil
            } label: {
                Text(Tr("移除这个表情包"))
                    .font(pf(16)).foregroundColor(C.red)
                    .frame(maxWidth: .infinity).frame(height: 50)
                    .background(C.cardBg)
            }
            .buttonStyle(.plain)
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .hidesTabBar()
    }

    private func load() async {
        if let r = try? await API.shared.stickerShop() {
            shop = r.shop
            mine = r.mine
        }
        loading = false
    }

    private func isAdded(_ p: StickerPack) -> Bool {
        guard let id = p.id else { return false }
        return mine.packList.contains { $0.id == id }
    }

    private func addPack(_ p: StickerPack) {
        guard let id = p.id else { return }
        Task {
            await API.shared.addStickerPack(id)
            await load()
            app.show(Tr("已添加"))
        }
    }

    private func removePack(_ p: StickerPack) {
        guard let id = p.id else { return }
        Task {
            await API.shared.removeStickerPack(id)
            await load()
            app.show(Tr("已移除"))
        }
    }

    private func addSingle(_ image: UIImage) {
        Task {
            guard let url = try? await API.shared.upload(image: image) else { return }
            await API.shared.addSingleSticker(url)
            await load()
            app.show(Tr("已添加到我的表情"))
        }
    }

    private func removeSingle(_ s: String) {
        Task {
            await API.shared.removeSingleSticker(s)
            await load()
            app.show(Tr("已删除"))
        }
    }
}

struct StatusView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var cats: [StatusCategory] = []
    @State private var picked: StatusItem? = nil
    @State private var pickedColor = ""
    @State private var caption = ""
    @State private var saving = false
    @FocusState private var typing: Bool

    @State private var myStatus: MyStatus? = nil

    private var hasMood: Bool {
        !((app.me?.moodText ?? "").isEmpty && (app.me?.moodIcon ?? "").isEmpty)
    }

    private let cols = [GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8),
                        GridItem(.flexible(), spacing: 8)]

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("状态"), back: { dismiss() }) {
                Button { save() } label: {
                    Text(Tr("就这样"))
                        .font(pf(15, .medium))
                        .foregroundColor(picked == nil ? C.subLabel : C.green)
                        .padding(.horizontal, 16)
                        .frame(height: L.navH)
                }
                .buttonStyle(.plain)
                .disabled(picked == nil || saving)
            }

            ScrollView {
                VStack(spacing: 10) {
                    composeRow
                    if hasMood, let ms = myStatus { myStatusCard(ms) }
                    ForEach(cats.indices, id: \.self) { i in
                        section(cats[i])
                    }
                    if hasMood { endRow }
                    Spacer().frame(height: 30)
                }
                .padding(.top, 10)
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .task {
            await load()
            myStatus = try? await API.shared.myStatus()
        }
    }

    private func myStatusCard(_ ms: MyStatus) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(ms.moodIcon ?? "").font(pf(18))
                Text(ms.moodText ?? "").font(pf(15, .medium)).foregroundColor(C.label)
                Spacer(minLength: 6)
                if let h = ms.hoursLeft {
                    Text(h <= 0 ? Tr("马上过期") : (Tr("还剩 ") + "\(h)" + Tr(" 小时")))
                        .font(pf(12.5)).foregroundColor(C.subLabel)
                }
            }
            if let views = ms.views, !views.isEmpty {
                Text(Tr("谁看过我的状态") + "（\(views.count)）")
                    .font(pf(12.5)).foregroundColor(C.subLabel)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(views, id: \.self) { v in
                            VStack(spacing: 4) {
                                Avatar(path: v.avatar ?? "", size: 36, radius: 18)
                                Text(v.name ?? "").font(pf(11)).foregroundColor(C.subLabel).lineLimit(1)
                            }
                            .frame(width: 46)
                        }
                    }
                }
            } else {
                Text(Tr("还没有人看过")).font(pf(12.5)).foregroundColor(C.subLabel)
            }
        }
        .padding(14)

        .background(
            ZStack {
                C.cardBg
                if !statusTint.isEmpty {
                    Color(hexString: statusTint).opacity(0.10)
                }
            }
        )
        .overlay(alignment: .leading) {
            if !statusTint.isEmpty {
                Capsule().fill(Color(hexString: statusTint)).frame(width: 3).padding(.vertical, 12)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        .padding(.horizontal, 12)
    }

    private var statusTint: String {
        let c = MoodColor.clean(app.me?.moodColor)
        if !c.isEmpty { return c }
        return MoodColor.clean(myStatus?.moodColor)
    }

    private var composeRow: some View {
        HStack(spacing: 10) {
            moodBox
            TextField("", text: $caption, prompt: Text(Tr("说点什么…")).foregroundColor(C.subLabel))
                .font(pf(14.5))
                .foregroundColor(C.label)
                .focused($typing)
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(Capsule().fill(C.fieldBg))
                .onChange(of: caption) { v in
                    if v.count > 30 { caption = String(v.prefix(30)) }
                }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)

        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        .padding(.horizontal, 12)
    }

    private var moodBox: some View {
        let icon = picked?.icon ?? ""
        let on = picked != nil
        return ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(on ? AnyShapeStyle(tileGradient(picked?.color ?? pickedColor))
                         : AnyShapeStyle(C.cardBg))
                .frame(width: 44, height: 44)
            if on {
                Text(icon.isEmpty ? "🙂" : icon).font(pf(22))
            } else {
                Text("＋").font(pf(20)).foregroundColor(C.subLabel)
            }
        }
    }

    private func section(_ c: StatusCategory) -> some View {
        let title = c.name ?? ""
        let items = c.items ?? []
        let catColor = MoodColor.clean(c.color)
        return VStack(alignment: .leading, spacing: 12) {

            HStack(spacing: 6) {
                Circle()
                    .fill(Color(hexString: catColor.isEmpty ? "#8A8F99" : catColor))
                    .frame(width: 6, height: 6)
                Text(Tr(title))
                    .font(pf(13, .medium))
                    .foregroundColor(C.subLabel)
                Spacer(minLength: 0)
            }
            .padding(.leading, 16)
            LazyVGrid(columns: cols, spacing: 10) {
                ForEach(items, id: \.self) { it in
                    tile(it, fallback: catColor)
                }
            }
            .padding(.horizontal, 12)
        }
        .padding(.top, 14)
        .padding(.bottom, 16)
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal, 12)
    }

    private func tile(_ it: StatusItem, fallback: String) -> some View {
        let own = MoodColor.clean(it.color)
        let base = own.isEmpty ? (fallback.isEmpty ? "#6F8A38" : fallback) : own
        let on = (picked?.id ?? "-") == (it.id ?? "?")
        return Button { pick(it, base: base) } label: {
            VStack(spacing: 7) {

                ZStack {
                    Circle().fill(Color.white.opacity(0.22)).frame(width: 34, height: 34)
                    Text(it.icon ?? "🙂").font(pf(19))
                }
                Text(Tr(it.label ?? "状态"))
                    .font(pf(12.5, .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 86)
            .background(tileGradient(base))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.white, lineWidth: on ? 2 : 0))
            .overlay(alignment: .topTrailing) {
                if on {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundColor(.white)
                        .background(Circle().fill(Color.black.opacity(0.18)).frame(width: 15, height: 15))
                        .padding(6)
                }
            }
            .shadow(color: Color.black.opacity(0.10), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(.plain)
    }

    private func tileGradient(_ raw: String) -> LinearGradient {
        let c1 = MoodColor.clean(raw)
        let base = c1.isEmpty ? "#6F8A38" : c1
        let c2 = MoodColor.shift(base, to: true)
        let c3 = MoodColor.shift(base, to: false)

        return LinearGradient(colors: [Color(hexString: c3.isEmpty ? base : c3),
                                       Color(hexString: base),
                                       Color(hexString: c2.isEmpty ? base : c2)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private var endRow: some View {
        Button { endMood() } label: {
            Text(Tr("结束状态"))
                .font(pf(15.5))
                .foregroundColor(C.red)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(C.cardBg)
        }
        .buttonStyle(.plain)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 12)
    }

    private func load() async {
        cats = (try? await API.shared.statusCategories()) ?? []
        if hasMood {
            pickedColor = MoodColor.clean(app.me?.moodColor)
            caption = app.me?.moodCaption ?? ""
        }
    }

    private func pick(_ it: StatusItem, base: String) {
        picked = it
        pickedColor = base
        typing = true
    }

    private func save() {
        guard let it = picked, !saving else { return }
        saving = true
        Task {
            await API.shared.setMood(it, caption: caption, fallbackColor: pickedColor)
            app.me = try? await API.shared.me()
            app.show(Tr("状态更新了"))
            saving = false
            dismiss()
        }
    }

    private func endMood() {
        Task {
            await API.shared.setMood(nil)
            app.me = try? await API.shared.me()
            app.show(Tr("状态已取消"))
            dismiss()
        }
    }
}

struct StatusDetailView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var info: MyStatus? = nil
    @State private var editing = false

    private var icon: String { info?.moodIcon ?? app.me?.moodIcon ?? "" }
    private var label: String { info?.moodLabel ?? app.me?.moodLabel ?? app.me?.moodText ?? "" }
    private var note: String { info?.moodCaption ?? app.me?.moodCaption ?? "" }
    private var c1: String {
        let mine = MoodColor.clean(info?.moodColor)
        return mine.isEmpty ? MoodColor.clean(app.me?.moodColor) : mine
    }
    private var c2: String {
        let mine = MoodColor.clean(info?.moodColor2)
        return mine.isEmpty ? MoodColor.clean(app.me?.moodColor2) : mine
    }
    private var viewers: [StatusViewer] { info?.views ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("我的状态"), back: { dismiss() }) {
                Button { editing = true } label: {
                    Text(Tr("更改状态"))
                        .font(pf(15))
                        .foregroundColor(C.green)
                        .padding(.horizontal, 16)
                        .frame(height: L.navH)
                }
                .buttonStyle(.plain)
            }

            ScrollView {
                VStack(spacing: 12) {
                    bigCard
                    viewersCard
                    Spacer().frame(height: 20)
                }
                .padding(.top, 12)
            }
            .background(C.pageBg)

            endButton
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .sheet(isPresented: $editing) { StatusView() }
        .task { await reload() }
        .onChange(of: editing) { on in
            if !on { Task { await reload() } }
        }
    }

    private var bigCard: some View {
        let base = c1.isEmpty ? "#5B7F42" : c1
        let second = c2.isEmpty ? MoodColor.shift(base, to: true) : c2
        return VStack(spacing: 10) {
            Text(icon.isEmpty ? "🙂" : icon).font(pf(44))
            if !label.isEmpty {
                Text(Tr(label)).font(pf(17, .medium)).foregroundColor(.white).lineLimit(1)
            }
            if !note.isEmpty {
                Text(note).font(pf(13.5)).foregroundColor(.white.opacity(0.92))
                    .multilineTextAlignment(.center).lineLimit(3)
            }
            Text(leftText).font(pf(11.5)).foregroundColor(.white.opacity(0.82))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 26)
        .padding(.horizontal, 18)
        .background(LinearGradient(colors: [Color(hexString: base),
                                            Color(hexString: second.isEmpty ? base : second)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .padding(.horizontal, 12)
    }

    private var leftText: String {
        let h = info?.hoursLeft ?? 0
        if h <= 0 { return Tr("24 小时后自动结束（不到 1 小时）") }
        return "24 小时后自动结束 · 还剩 \(h) 小时"
    }

    private var viewersCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(Tr("谁看过我"))
                    .font(pf(14, .medium))
                    .foregroundColor(C.label)
                Spacer(minLength: 0)
                Text(Lang.isJapanese
                     ? "\(info?.viewerCount ?? viewers.count) 人が閲覧"
                     : (Lang.isEnglish ? "\(info?.viewerCount ?? viewers.count) viewers"
                                       : "\(info?.viewerCount ?? viewers.count) 人"))
                    .font(pf(13))
                    .foregroundColor(C.subLabel)
            }
            .padding(.horizontal, 15)
            .frame(height: 46)
            HairLine(inset: 15)
            if viewers.isEmpty {
                Text(Tr("还没有人看过你的状态"))
                    .font(pf(13))
                    .foregroundColor(C.subLabel)
                    .padding(.horizontal, 15)
                    .padding(.vertical, 18)
            } else {
                ForEach(viewers, id: \.self) { v in
                    viewerRow(v)
                }
            }
        }
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 12)
    }

    private func viewerRow(_ v: StatusViewer) -> some View {
        HStack(spacing: 10) {
            Avatar(path: v.avatar ?? "", size: 34, radius: 17, circle: true)
            Text(v.name ?? Tr("好友"))
                .font(pf(15))
                .foregroundColor(C.label)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(TimeFmt.list(v.at))
                .font(pf(12))
                .foregroundColor(C.subLabel)
                .fixedSize()
        }
        .padding(.horizontal, 15)
        .frame(height: 54)
    }

    private var endButton: some View {
        Button { endIt() } label: {
            Text(Tr("结束状态"))
                .font(pf(15.5))
                .foregroundColor(C.red)
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .background(C.cardBg)
        }
        .buttonStyle(.plain)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, max(10, L.safeBottom))
    }

    private func reload() async {
        info = try? await API.shared.myStatus()
        app.me = try? await API.shared.me()
    }

    private func endIt() {
        Task {
            await API.shared.endMyStatus()
            app.me = try? await API.shared.me()
            app.show(Tr("状态已取消"))
            dismiss()
        }
    }
}

struct FriendStatusView: View {
    @Environment(\.dismiss) private var dismiss
    let user: User

    private var base: String {
        let c = MoodColor.clean(user.moodColor)
        return c.isEmpty ? "#5B7F42" : c
    }
    private var second: String {
        let c = MoodColor.clean(user.moodColor2)
        return c.isEmpty ? MoodColor.shift(base, to: true) : c
    }
    private var label: String {
        let l = (user.moodLabel ?? "").trimmingCharacters(in: .whitespaces)
        return l.isEmpty ? (user.moodText ?? "") : l
    }
    private var note: String { user.moodCaption ?? "" }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("状态"), back: { dismiss() })
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 10) {
                        Text(user.moodIcon ?? "🙂").font(pf(46))
                        if !label.isEmpty {
                            Text(Tr(label)).font(pf(17, .medium)).foregroundColor(.white)
                        }
                        if !note.isEmpty {
                            Text(note).font(pf(13.5)).foregroundColor(.white.opacity(0.92))
                                .multilineTextAlignment(.center)
                        }
                        Text(leftText).font(pf(11.5)).foregroundColor(.white.opacity(0.82))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
                    .padding(.horizontal, 18)
                    .background(LinearGradient(colors: [Color(hexString: base),
                                                        Color(hexString: second.isEmpty ? base : second)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(.horizontal, 12)
                    Spacer().frame(height: 20)
                }
                .padding(.top, 12)
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
    }

    private var leftText: String {
        let exp = Double(user.moodExpiresAt ?? 0)
        guard exp > 0 else { return Tr("24 小时内有效") }
        let left = (exp - Date().timeIntervalSince1970 * 1000) / 3600000
        if left <= 0 { return Tr("已经结束了") }
        if left < 1 { return Tr("24 小时内有效（不到 1 小时）") }
        return "24 小时内有效 · 还剩 \(Int(left.rounded())) 小时"
    }
}

struct FriendsStatusView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var picked: User? = nil

    @State private var bursting: String = ""

    @State private var localLikes: [String: Int] = [:]
    @State private var localMine: [String: Bool] = [:]

    @State private var listening: [String: FriendNowPlaying] = [:]

    private var list: [User] {
        app.contacts.filter { u in
            !((u.moodText ?? "").isEmpty && (u.moodIcon ?? "").isEmpty)
        }
    }

    var body: some View {
        VStack(spacing: 0) {

            ZStack {
                NavBar(title: UIConfig.text("friendsStatusTitle", ""), back: { dismiss() })
                if UIConfig.text("friendsStatusTitle", "").isEmpty {
                    StatusRingIcon()
                        .allowsHitTesting(false)
                }
            }

            if list.isEmpty {
                VStack(spacing: 10) {
                    Text("🙂").font(pf(30))
                    Text(Tr("朋友们现在都没挂状态")).font(pf(15)).foregroundColor(C.label)
                    Text(Tr("等好友在「我 → 状态」里挂一个，这里就会显示"))
                        .font(pf(12.5)).foregroundColor(C.subLabel)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 70)
                Spacer(minLength: 0)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {

                        ForEach(sections) { sec in
                            dayHeader(sec.day)
                            ForEach(sec.groups) { g in
                                groupHeader(g)
                                ForEach(g.users) { u in
                                    Button { picked = u } label: { row(u) }
                                        .buttonStyle(.plain)
                                    HairLine(inset: 72)
                                }
                            }
                        }
                    }
                    Spacer().frame(height: 30)
                }
                .background(C.pageBg)
            }
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .sheet(item: $picked) { u in
            NavigationStack { FriendStatusView(user: u).environmentObject(app) }
        }
        .task {
            if let list = await API.shared.friendsNowPlaying() {
                var m: [String: FriendNowPlaying] = [:]
                for f in list { m[f.id] = f }
                listening = m
            }
        }
    }

    private func row(_ u: User) -> some View {
        return HStack(spacing: 12) {
            Avatar(path: u.avatarPath, size: 40, radius: 5)
            VStack(alignment: .leading, spacing: 3) {
                Text(u.name).font(pf(16)).foregroundColor(C.label).lineLimit(1)
                if let f = listening[u.id] {

                    HStack(spacing: 4) {
                        Image(systemName: "music.note").font(.system(size: 10.5))
                        Text(Tr("在听《") + f.title + "》").lineLimit(1)
                    }
                    .font(pf(12))
                    .foregroundColor(Color(hex: 0x576B95))
                }
                Text(left(u)).font(pf(12)).foregroundColor(C.subLabel).lineLimit(1)
            }
            Spacer(minLength: 6)

            Button { like(u) } label: {
                ZStack {
                    Image(systemName: liked(u) ? "heart.fill" : "heart")
                        .font(.system(size: 17))
                        .foregroundColor(liked(u) ? Color(hex: 0xFF4868) : C.subLabel)
                    if bursting == u.id { HeartBurst() }
                    if likeCount(u) > 0 {
                        Text("\(likeCount(u))")
                            .font(pf(10))
                            .foregroundColor(C.subLabel)
                            .offset(x: 13, y: 9)
                    }
                }
                .frame(width: 42, height: 42)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Text(u.moodIcon ?? "").font(pf(18))
        }
        .padding(.horizontal, 16)
        .frame(height: 62)
        .contentShape(Rectangle())
    }

    private func liked(_ u: User) -> Bool {
        if let v = localMine[u.id] { return v }
        return (u.moodLikes ?? []).contains(app.me?.id ?? "")
    }

    private func likeCount(_ u: User) -> Int {
        if let n = localLikes[u.id] { return n }
        return u.moodLikeCount ?? (u.moodLikes ?? []).count
    }

    private func like(_ u: User) {
        let now = !liked(u)
        localMine[u.id] = now
        localLikes[u.id] = max(0, likeCount(u) + (now ? 1 : -1))
        if now { bursting = u.id }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            if bursting == u.id { bursting = "" }
        }
        Task {
            if let r = await API.shared.statusLike(u.id) {
                localMine[u.id] = r.liked
                localLikes[u.id] = r.count
            }
            await app.loadContacts()
        }
    }

    private struct StatusGroup: Identifiable {
        var id: String { key }
        var key: String
        var icon: String
        var users: [User]
    }

    private struct DaySection: Identifiable {
        var id: String { day }
        var day: String
        var groups: [StatusGroup]
    }

    private var sections: [DaySection] {
        var order: [String] = []
        var byDay: [String: [User]] = [:]
        for u in list.sorted(by: { setAt($0) > setAt($1) }) {
            let d = dayOf(setAt(u))
            if byDay[d] == nil { byDay[d] = []; order.append(d) }
            byDay[d]?.append(u)
        }
        return order.map { d in
            let users = byDay[d] ?? []
            var gOrder: [String] = []
            var byKey: [String: StatusGroup] = [:]
            for u in users {
                let label = ((u.moodLabel ?? "").isEmpty ? (u.moodText ?? "") : (u.moodLabel ?? ""))
                let key = label.isEmpty ? Tr("状态") : label
                if byKey[key] == nil {
                    byKey[key] = StatusGroup(key: key, icon: u.moodIcon ?? "", users: [])
                    gOrder.append(key)
                }
                byKey[key]?.users.append(u)
            }
            return DaySection(day: d, groups: gOrder.compactMap { byKey[$0] })
        }
    }

    private func setAt(_ u: User) -> Double {
        let exp = Double(u.moodExpiresAt ?? 0)
        return exp > 0 ? (exp - 24 * 3600 * 1000) : 0
    }

    private func dayOf(_ ms: Double) -> String {
        guard ms > 0 else { return Tr("更早") }
        let d = Date(timeIntervalSince1970: ms / 1000)
        let cal = Calendar.current
        if cal.isDateInToday(d) { return Tr("今天") }
        if cal.isDateInYesterday(d) { return Tr("昨天") }
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: d),
                                      to: cal.startOfDay(for: Date())).day ?? 99
        if days == 2 { return Tr("前天") }
        return cal.isDate(d, equalTo: Date(), toGranularity: .year)
            ? TimeFmt.monthDay(d)
            : TimeFmt.yearMonthDay(d)
    }

    private func dayHeader(_ t: String) -> some View {
        HStack {
            Text(t).font(pf(13)).foregroundColor(C.subLabel)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 6)
    }

    private func groupHeader(_ g: StatusGroup) -> some View {
        HStack(spacing: 5) {
            if !g.icon.isEmpty { Text(g.icon).font(pf(14)) }
            Text("\(g.users.count) " + Tr("个朋友在") + g.key)
                .font(pf(14))
                .foregroundColor(Color(hex: 0x576B95))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 4)
    }

    private func left(_ u: User) -> String {
        let exp = Double(u.moodExpiresAt ?? 0)
        guard exp > 0 else { return "" }
        let h = (exp - Date().timeIntervalSince1970 * 1000) / 3600000
        if h <= 0 { return "" }
        if h < 1 { return Tr("还剩不到 1 小时") }
        return Tr("还剩 ") + String(Int(h.rounded())) + Tr(" 小时")
    }
}

struct StatusRingIcon: View {
    var size: CGFloat = 26
    var color: Color = C.label

    var body: some View {
        Circle()
            .trim(from: 0.04, to: 0.96)
            .stroke(color, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .frame(width: size, height: size)
    }
}

struct HeartBurst: View {
    var intensity: CGFloat = 1.15
    @State private var t: CGFloat = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(
                    AngularGradient(
                        colors: [
                            Color(hex: 0xFF315A), Color(hex: 0xFF86A2),
                            Color(hex: 0xFFC45C), Color(hex: 0xFF315A)
                        ],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 2.2 * intensity, lineCap: .round)
                )
                .frame(width: 20, height: 20)
                .scaleEffect(0.45 + t * 5.6 * intensity)
                .opacity(Double(1 - t) * 0.78)

            Circle()
                .fill(RadialGradient(
                    colors: [.white.opacity(0.72), Color(hex: 0xFF7792).opacity(0.18), .clear],
                    center: .center,
                    startRadius: 1,
                    endRadius: 28 * intensity
                ))
                .frame(width: 58 * intensity, height: 58 * intensity)
                .scaleEffect(0.25 + t * 1.35)
                .opacity(Double(1 - t) * 0.66)

            ZStack {
                Image(systemName: "heart.fill")
                    .font(.system(size: 18 * intensity, weight: .bold))
                    .foregroundStyle(LinearGradient(
                        colors: [Color(hex: 0xFF8FA6), Color(hex: 0xFF3D62), Color(hex: 0xE9204C)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .shadow(color: Color(hex: 0xFF3158).opacity(0.50),
                            radius: 9 * intensity, y: 2)

                Image(systemName: "sparkle")
                    .font(.system(size: 5.5 * intensity, weight: .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .offset(x: -3.6 * intensity, y: -3.8 * intensity)
            }
            .scaleEffect(1 + t * 2.15)
            .opacity(Double(1 - t))

            ForEach(0..<22, id: \.self) { i in
                let angle = Double(i) / 22 * 2 * Double.pi + Double(i % 3) * 0.11
                let distance = CGFloat(15 + (i % 5) * 3)
                    + t * CGFloat(48 + (i % 4) * 10) * intensity
                Group {
                    if i % 6 == 0 {
                        Image(systemName: "sparkle")
                            .font(.system(size: 8.5 * intensity, weight: .bold))
                            .foregroundStyle(Color(hex: i % 2 == 0 ? 0xFFD36A : 0xFFFFFF))
                    } else if i % 5 == 0 {
                        Circle()
                            .fill(Color(hex: 0xFFD978))
                            .frame(width: 3.2 * intensity, height: 3.2 * intensity)
                    } else {
                        Image(systemName: "heart.fill")
                            .font(.system(size: (i % 3 == 0 ? 8 : 10) * intensity,
                                           weight: .bold))
                            .foregroundStyle(i % 2 == 0
                                             ? Color(hex: 0xFF4F72)
                                             : Color(hex: 0xFF9BB0))
                    }
                }
                    .rotationEffect(.degrees(Double(t) * Double(45 + i * 13)))
                    .scaleEffect(1.12 - t * 0.46)
                    .offset(x: CGFloat(cos(angle)) * distance,
                            y: CGFloat(sin(angle)) * distance - t * 7 * intensity)
                    .opacity(Double(1 - t))
            }

            ForEach(0..<28, id: \.self) { i in
                let angle = Double(i) / 28 * 2 * Double.pi
                    + sin(Double(i) * 1.73) * 0.12
                let startRadius = CGFloat(18 + (i * 17) % 25)
                let distance = startRadius
                    + t * CGFloat(52 + (i % 5) * 11) * intensity
                let grain = CGFloat(1.15 + Double((i * 7) % 11) * 0.17) * intensity
                let gravity = t * t * CGFloat(7 + (i % 3) * 4) * intensity
                Group {
                    if i % 7 == 0 {
                        Capsule()
                            .fill(i % 2 == 0
                                  ? Color(hex: 0xFFE1A1)
                                  : Color(hex: 0xFF8FA7))
                            .frame(width: grain * 0.72, height: grain * 2.9)
                    } else {
                        Circle()
                            .fill(i % 4 == 0
                                  ? Color.white
                                  : (i % 4 == 1
                                     ? Color(hex: 0xFFD77D)
                                     : (i % 4 == 2
                                        ? Color(hex: 0xFF6F8E)
                                        : Color(hex: 0xFFA5B8))))
                            .frame(width: grain, height: grain)
                    }
                }
                    .rotationEffect(.degrees(Double(t) * Double(65 + i * 9)))
                    .offset(x: CGFloat(cos(angle)) * distance,
                            y: CGFloat(sin(angle)) * distance + gravity)
                    .opacity(pow(Double(1 - t), 1.38))
            }

            ForEach(0..<8, id: \.self) { i in
                Capsule()
                    .fill(i % 2 == 0
                          ? Color(hex: 0xFF6F8D).opacity(0.72)
                          : Color(hex: 0xFFC65C).opacity(0.64))
                    .frame(width: 1.7 * intensity, height: 8 * intensity)
                    .offset(y: -(21 * intensity + t * 66 * intensity))
                    .rotationEffect(.degrees(Double(i) / 8 * 360))
                    .opacity(Double(1 - t) * 0.72)
            }
        }
        .frame(width: 0, height: 0)
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 0.86)) { t = 1 }
        }
    }
}

struct WalletCardView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("卡包"), back: { dismiss() })
            ScrollView {
                VStack(spacing: 0) {
                    GroupCard {
                        row("零钱", "¥\(moneyFmt(app.me?.balance ?? 0))")
                        HairLine(inset: 16)
                        row("建设银行储蓄卡", "尾号 2125")
                        HairLine(inset: 16)
                        row("单笔转账限额", "¥20000")
                    }
                    .padding(.top, 8)
                    Spacer().frame(height: 30)
                }
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(pf(17)).foregroundColor(C.label)
            Spacer()
            Text(value).font(pf(15)).foregroundColor(C.subLabel)
        }
        .padding(.horizontal, 16)
        .frame(height: 56)
    }
}

struct WorksView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var works: [FeedItem] = []
    @State private var likedWorks: [FeedItem] = []
    @State private var playing: FeedItem?
    @State private var loading = true
    @State private var tab = 0
    @State private var loadError = ""
    @State private var showCoverPicker = false
    @State private var coverPreview: UIImage?
    @State private var coverBusy = false
    @State private var social: API.FeedSocialStats?
    @State private var showPublisher = false
    @State private var showProfileEdit = false
    @State private var selectedWorkIds: Set<String> = []
    @State private var isManagingWorks = false
    @State private var deletingWorks = false
    @State private var showDeleteConfirmation = false
    @Namespace private var worksTabsNS
    @Environment(\.colorScheme) private var scheme

    private enum Metrics {
        static let coverHeight: CGFloat = 252
        static let avatarSize: CGFloat = 84
        static let avatarOverlap: CGFloat = 54
        static let horizontalInset: CGFloat = 16
        static let identitySpacing: CGFloat = 12
        static let editHeight: CGFloat = 34
        static let statsHeight: CGFloat = 72
        static let tabHeight: CGFloat = 48
        static let gridSpacing: CGFloat = 8
        static let gridInset: CGFloat = 12
        static let tileAspectRatio: CGFloat = 3.0 / 4.0
        static let tileCornerRadius: CGFloat = 14
    }

    private let cols = Array(
        repeating: GridItem(.flexible(), spacing: Metrics.gridSpacing),
        count: 3
    )

    private var worksCanvas: Color {
        scheme == .dark ? Color(hex: 0x151517) : C.pageBg
    }

    private var publicWorks: [FeedItem] {
        works.filter { !isPrivate($0) }
    }

    private var privateWorks: [FeedItem] {
        works.filter { isPrivate($0) }
    }

    private var visibleWorks: [FeedItem] {
        switch tab {
        case 1: return likedWorks
        case 2: return privateWorks
        default: return publicWorks
        }
    }

    private var manageableWorks: [FeedItem] {
        guard tab != 1 else { return [] }
        return visibleWorks.filter { canDeleteWork($0) }
    }

    private var totalLikes: Int {
        works.reduce(0) { $0 + max(0, $1.likes ?? 0) }
    }

    private var profileCover: String {
        (app.me?.worksCover ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                LazyVStack(spacing: 0) {
                    profileHeader

                    if loading && works.isEmpty {
                        loadingState
                    } else if !loadError.isEmpty && works.isEmpty {
                        errorState
                    } else if visibleWorks.isEmpty {
                        emptyState
                    } else {
                        LazyVGrid(columns: cols, spacing: Metrics.gridSpacing) {
                            ForEach(visibleWorks) { work in
                                Button {
                                    if isManagingWorks && canDeleteWork(work) {
                                        toggleWorkSelection(work)
                                    } else if !deletingWorks {
                                        playing = work
                                    }
                                } label: {
                                    workTile(work)
                                }
                                .buttonStyle(XDesignPressStyle(
                                    scale: isManagingWorks ? 0.97 : 0.985
                                ))
                                .accessibilityLabel(workAccessibilityLabel(work))
                                .accessibilityValue(
                                    workAccessibilitySelection(work)
                                )
                                .accessibilityAddTraits(
                                    isWorkSelected(work) ? .isSelected : []
                                )
                            }
                        }
                        .padding(.horizontal, Metrics.gridInset)
                        .padding(.top, Metrics.gridSpacing)
                    }
                }
                .padding(.bottom, max(24, L.safeBottom + 18))
            }
            .background(worksCanvas.ignoresSafeArea())
            .refreshable { await reload() }

            topControls
        }
        .background(worksCanvas.ignoresSafeArea(edges: .top))
        .ignoresSafeArea(edges: .top)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            tabs
                .padding(.top, 6)
                .padding(.bottom, max(8, L.safeBottom + 6))
                .background(Color.clear)
        }
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .fullScreenCover(item: $playing) { w in
            ChannelsView(startingItems: visibleWorks,
                         startingItemID: w.id)
                .environmentObject(app)
        }
        .fullScreenCover(
            isPresented: $showPublisher,
            onDismiss: { Task { await reload() } }
        ) {
            ChannelsView(openPublisherOnAppear: true)
                .environmentObject(app)
        }
        .fullScreenCover(
            isPresented: $showProfileEdit,
            onDismiss: { Task { await reload() } }
        ) {
            NavigationStack {
                ProfileEditView()
                    .environmentObject(app)
            }
        }
        .sheet(isPresented: $showCoverPicker) {
            PhotosPicker(limit: 1) { images in
                showCoverPicker = false
                if let image = images.first { changeCover(image) }
            }
        }
        .confirmationDialog(
            Tr("删除所选作品？"),
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(Tr("删除作品"), role: .destructive) {
                showDeleteConfirmation = false
                deleteSelectedWorks()
            }
            Button(Tr("取消"), role: .cancel) {
                showDeleteConfirmation = false
            }
        } message: {
            Text(Tr("删除后无法恢复。"))
        }
        .task { await reload() }
    }

    @ViewBuilder
    private var topControls: some View {
        ZStack {
            HStack(spacing: 8) {
            if isManagingWorks {
                Button {
                    finishManagingWorks()
                } label: {
                    Text(Tr("取消"))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 15)
                        .frame(height: 44)
                        .background {
                            NativeMediaGlassSurface(
                                shape: AnyShape(Capsule(style: .continuous)),
                                interactive: true
                            )
                        }
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .disabled(deletingWorks)
                .accessibilityLabel(Tr("退出管理作品"))

                Spacer(minLength: 0)

                Button {
                    showDeleteConfirmation = true
                } label: {
                    HStack(spacing: 5) {
                        if deletingWorks {
                            ProgressView()
                                .controlSize(.mini)
                                .tint(.white)
                        } else {
                            Image(systemName: "trash")
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        Text(deleteActionTitle)
                            .font(.system(size: 14, weight: .semibold))
                            .monospacedDigit()
                            .lineLimit(1)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .frame(minWidth: 84, minHeight: 44)
                    .background {
                        ZStack {
                            if !selectedWorkIds.isEmpty {
                                Capsule(style: .continuous)
                                    .fill(C.red.opacity(0.88))
                            }
                            NativeMediaGlassSurface(
                                shape: AnyShape(Capsule(style: .continuous)),
                                interactive: true
                            )
                        }
                    }
                }
                .buttonStyle(XDesignPressStyle(scale: 0.94))
                .disabled(selectedWorkIds.isEmpty || deletingWorks)
                .accessibilityLabel(
                    selectedWorkIds.isEmpty
                        ? Tr("删除作品")
                        : deleteActionTitle
                )
            } else {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background {
                            NativeMediaGlassSurface(
                                shape: AnyShape(Circle()),
                                interactive: true
                            )
                        }
                }
                .buttonStyle(XDesignPressStyle(scale: 0.92))
                .accessibilityLabel(Tr("返回"))

                Spacer(minLength: 0)

                Menu {
                    Button {
                        showCoverPicker = true
                    } label: {
                        Label(Tr("更换背景"), systemImage: "photo")
                    }
                    .disabled(coverBusy)

                    if tab != 1 {
                        Divider()
                        Button {
                            beginManagingWorks()
                        } label: {
                            Label(Tr("管理作品"), systemImage: "checkmark.circle")
                        }
                        .disabled(manageableWorks.isEmpty)
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background {
                            NativeMediaGlassSurface(
                                shape: AnyShape(Circle()),
                                interactive: true
                            )
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("作品操作"))
            }
            }

            Text(
                isManagingWorks
                    ? "\(Tr("已选择")) \(selectedWorkIds.count)"
                    : Tr("作品")
            )
            .font(.system(size: 15.5, weight: .semibold))
            .foregroundStyle(.white)
            .monospacedDigit()
            .padding(.horizontal, 17)
            .frame(height: 38)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Capsule(style: .continuous)),
                    interactive: false,
                    showsEdge: true,
                    clear: true,
                    tint: scheme == .dark
                        ? Color.black.opacity(0.20)
                        : Color.white.opacity(0.10),
                    veilStrength: 0.18
                )
            }
            .overlay {
                Capsule(style: .continuous)
                    .stroke(Color.white.opacity(0.22), lineWidth: 0.6)
            }
            .allowsHitTesting(false)
            .accessibilityLabel(
                isManagingWorks
                    ? "\(Tr("已选择")) \(selectedWorkIds.count) \(Tr("项"))"
                    : Tr("作品")
            )
        }
        .padding(.horizontal, 12)
        .padding(.top, L.safeTop + 8)
    }

    private var profileHeader: some View {
        VStack(spacing: 0) {
            coverBanner

            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: Metrics.identitySpacing) {
                ZStack(alignment: .bottomTrailing) {
                    Button { showPublisher = true } label: {
                        Avatar(path: app.me?.avatarPath ?? "",
                               size: Metrics.avatarSize,
                               radius: Metrics.avatarSize / 2,
                               circle: true,
                               level: GrowthStore.shared.shownLevel)
                            .overlay {
                                Circle().stroke(
                                    scheme == .dark
                                        ? Color.white.opacity(0.20)
                                        : Color.black.opacity(0.10),
                                    lineWidth: 1
                                )
                            }
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.95))

                    Button { showPublisher = true } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(
                                Color(hex: 0x9A6BFF),
                                in: Circle()
                            )
                            .overlay {
                                Circle().stroke(worksCanvas, lineWidth: 2)
                            }
                    }
                    .buttonStyle(XDesignPressStyle(scale: 0.88))
                    .offset(x: 2, y: 2)
                    .accessibilityLabel(Tr("发布作品"))
                }
                .frame(
                    width: Metrics.avatarSize,
                    height: Metrics.avatarSize,
                    alignment: .bottomTrailing
                )

                VStack(alignment: .leading, spacing: 5) {
                    Text(app.me?.name ?? Tr("星言用户"))
                        .nicknameStyle(.profile)
                        .foregroundColor(C.label)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    Text("@" + (app.me?.username ?? "—"))
                        .font(pf(12.5, .medium))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
                .padding(.top, 12)

                Button { showProfileEdit = true } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(Tr("编辑主页"))
                            .font(.system(size: 12.5, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(C.label)
                    .padding(.horizontal, 11)
                    .frame(
                        minWidth: Metrics.avatarSize,
                        minHeight: Metrics.editHeight
                    )
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(
                                Capsule(style: .continuous)
                            ),
                            interactive: true,
                            showsEdge: true,
                            clear: true,
                            tint: nil
                        )
                    }
                }
                .buttonStyle(XDesignPressStyle(scale: 0.96))
                .padding(.top, 8)
                .layoutPriority(2)
                .accessibilityLabel(Tr("编辑主页"))
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                profileIntroSection
            }
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        RoundedRectangle(
                            cornerRadius: 28,
                            style: .continuous
                        )
                    ),
                    interactive: false,
                    showsEdge: true,
                    clear: true,
                    tint: worksCanvas.opacity(0.12),
                    veilStrength: 0.20
                )
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: 28,
                    style: .continuous
                )
                .stroke(
                    scheme == .dark
                        ? Color.white.opacity(0.12)
                        : Color.white.opacity(0.72),
                    lineWidth: 0.65
                )
            }
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.26 : 0.12),
                radius: 24,
                y: 10
            )
            .padding(.horizontal, 12)
            .padding(.top, -Metrics.avatarOverlap)

            socialMetricsBar
                .frame(height: Metrics.statsHeight)
                .padding(.bottom, Metrics.horizontalInset)
        }
        .background(worksCanvas)
    }

    private var profileIntroSection: some View {
        let intro = (app.me?.bio ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Button {
            showProfileEdit = true
        } label: {
            Text(intro.isEmpty ? Tr("点击添加个人介绍") : intro)
                .font(pf(13.5))
                .foregroundStyle(
                    intro.isEmpty
                        ? C.subLabel.opacity(0.74)
                        : C.label.opacity(0.82)
                )
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(
                    maxWidth: .infinity,
                    minHeight: 36,
                    alignment: .topLeading
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
                .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.98))
        .padding(.top, 2)
    }

    private var coverBanner: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [Color(hex: 0x202329), Color(hex: 0x0D0E10)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            if !profileCover.isEmpty {
                if let coverPreview {
                    Image(uiImage: coverPreview)
                        .resizable()
                        .scaledToFill()
                } else {
                    RemoteImage(path: profileCover, mode: .fill, maxSide: 1600)
                }
            }
            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.40), location: 0),
                    .init(color: .black.opacity(0.16), location: 0.24),
                    .init(color: .black.opacity(0.06), location: 0.58),
                    .init(color: .black.opacity(0.68), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            LinearGradient(
                colors: [
                    .clear,
                    worksCanvas.opacity(scheme == .dark ? 0.18 : 0.10),
                    worksCanvas
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 86)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)
            let province = (app.me?.ipProvince ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !province.isEmpty {
                Text(province)
                    .font(pf(10.5, .medium))
                    .foregroundColor(.white.opacity(0.78))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(.black.opacity(0.26), in: Capsule())
                    .padding(.leading, 14)
                    .padding(.bottom, 18)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: .bottomLeading
                    )
            }

            if coverBusy {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.05)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black.opacity(0.18))
                    .accessibilityLabel(Tr("正在更换背景"))
            }
        }
        .frame(height: Metrics.coverHeight)
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 30,
                bottomTrailingRadius: 30,
                topTrailingRadius: 0,
                style: .continuous
            )
        )
    }

    private func changeCover(_ image: UIImage) {
        guard !coverBusy else { return }
        coverBusy = true
        coverPreview = image
        Task {
            guard let url = try? await API.shared.upload(image: image) else {
                coverBusy = false
                app.show(Tr("背景上传失败，请重试"))
                return
            }
            ImageStore.shared.put(url, image)
            if let data = image.jpegData(compressionQuality: 0.92) {
                ImageStore.shared.diskWrite(url, data)
            }
            do {
                try await API.shared.updateMeChecked(["worksCover": url])
                app.applyMyProfileFields(["worksCover": url])
                coverPreview = nil
            } catch {
                app.show((error as? APIError)?.errorDescription ?? Tr("背景保存失败"))
            }
            coverBusy = false
        }
    }

    private func socialMetric(_ value: String, _ title: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(
                    size: 17,
                    weight: .semibold
                ))
                .foregroundColor(C.label)
                .monospacedDigit()
                .minimumScaleFactor(0.72)
                .lineLimit(1)
            Text(title)
                .font(.system(size: 11, weight: .regular))
                .foregroundColor(C.subLabel)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 40)
        .accessibilityElement(children: .combine)
    }

    private var socialMetricsBar: some View {
        let items = [
            (metric(social?.works ?? works.count), Tr("作品")),
            (metric(social?.likes ?? totalLikes), Tr("获赞")),
            (metric(social?.mutual ?? 0), Tr("互关")),
            (metric(social?.following ?? 0), Tr("关注")),
            (metric(social?.followers ?? 0), Tr("粉丝"))
        ]
        return HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                socialMetric(item.0, item.1)
            }
        }
        .padding(.horizontal, 8)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 24,
                        style: .continuous
                    )
                ),
                interactive: false,
                showsEdge: true,
                clear: true,
                tint: worksCanvas.opacity(0.14),
                veilStrength: 0.18
            )
        }
        .overlay {
            RoundedRectangle(
                cornerRadius: 24,
                style: .continuous
            )
            .stroke(C.hairline.opacity(0.56), lineWidth: 0.6)
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.20 : 0.06),
            radius: 14,
            y: 6
        )
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    private var tabs: some View {
        let entries: [(String, Int, String)] = [
            (Tr("作品"), works.count, "rectangle.grid.2x2"),
            (Tr("喜欢"), likedWorks.count, "heart"),
            (Tr("私密"), privateWorks.count, "lock")
        ]
        return HStack(spacing: 2) {
            ForEach(Array(entries.enumerated()), id: \.offset) { i, entry in
                Button {
                    guard tab != i else { return }
                    if isManagingWorks {
                        selectedWorkIds.removeAll()
                        isManagingWorks = false
                    }
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(.interactiveSpring(
                        response: 0.34,
                        dampingFraction: 0.80,
                        blendDuration: 0.04
                    )) {
                        tab = i
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: entry.2)
                            .font(.system(
                                size: 13,
                                weight: tab == i ? .semibold : .medium
                            ))
                        Text(entry.0)
                            .font(.system(
                                size: 13.5,
                                weight: tab == i ? .semibold : .medium
                            ))
                        Text(metric(entry.1))
                            .font(.system(
                                size: 10.5,
                                weight: .semibold,
                                design: .rounded
                            ))
                            .monospacedDigit()
                    }
                    .foregroundStyle(tab == i ? C.label : C.subLabel)
                    .frame(maxWidth: .infinity)
                    .frame(height: Metrics.tabHeight)
                    .background {
                        if tab == i {
                            Capsule(style: .continuous)
                                .fill(
                                    Color.primary.opacity(
                                        scheme == .dark ? 0.12 : 0.075
                                    )
                                )
                                .overlay {
                                    Capsule(style: .continuous)
                                        .stroke(
                                            Color.white.opacity(
                                                scheme == .dark ? 0.13 : 0.48
                                            ),
                                            lineWidth: 0.6
                                        )
                                }
                                .matchedGeometryEffect(
                                    id: "works-tab-indicator",
                                    in: worksTabsNS
                                )
                        }
                    }
                    .contentShape(Capsule(style: .continuous))
                }
                .buttonStyle(XDesignPressStyle(scale: 0.96))
                .accessibilityAddTraits(tab == i ? .isSelected : [])
            }
        }
        .padding(4)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 28,
                        style: .continuous
                    )
                ),
                interactive: false,
                showsEdge: true,
                clear: true,
                tint: worksCanvas.opacity(0.16),
                veilStrength: 0.18
            )
        }
        .overlay {
            RoundedRectangle(
                cornerRadius: 28,
                style: .continuous
            )
            .stroke(
                scheme == .dark
                    ? Color.white.opacity(0.12)
                    : Color.white.opacity(0.66),
                lineWidth: 0.6
            )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.28 : 0.10),
            radius: 18,
            y: 8
        )
        .padding(.horizontal, 14)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Tr("作品分类"))
    }

    private var loadingState: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text(Tr("正在加载作品"))
                .font(pf(13))
                .foregroundColor(C.subLabel)
        }
        .frame(maxWidth: .infinity, minHeight: 280)
    }

    private var errorState: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 32, weight: .light))
                .foregroundColor(C.subLabel)
            Text(Tr("作品加载失败"))
                .font(pf(15, .medium))
                .foregroundColor(C.label)
            Text(loadError)
                .font(pf(12.5))
                .foregroundColor(C.subLabel)
                .multilineTextAlignment(.center)
                .lineLimit(2)
            Button {
                Task { await reload() }
            } label: {
                Text(Tr("重试"))
                    .font(pf(14, .semibold))
                    .foregroundColor(C.label)
                    .padding(.horizontal, 20)
                    .frame(height: 36)
                    .background(C.fieldBg, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 30)
        .frame(maxWidth: .infinity, minHeight: 280)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: emptySymbol)
                .font(.system(size: 34, weight: .light))
                .foregroundColor(C.subLabel.opacity(0.9))
            Text(emptyTitle)
                .font(pf(15, .medium))
                .foregroundColor(C.label)
            Text(emptySubtitle)
                .font(pf(12.5))
                .foregroundColor(C.subLabel)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 280)
        .padding(.horizontal, 30)
    }

    private var emptySymbol: String {
        switch tab {
        case 1: return "heart"
        case 2: return "lock"
        default: return "play.rectangle"
        }
    }

    private var emptyTitle: String {
        switch tab {
        case 1: return Tr("还没有喜欢的作品")
        case 2: return Tr("还没有私密作品")
        default: return Tr("还没有作品")
        }
    }

    private var emptySubtitle: String {
        switch tab {
        case 1: return Tr("你点过喜欢的作品会出现在这里")
        case 2: return Tr("设为私密或草稿的作品会出现在这里")
        default: return Tr("发布第一条作品后，会在这里按封面排列")
        }
    }

    private func reload() async {
        loading = true
        loadError = ""

        var mine: [FeedItem] = []
        var all: [FeedItem] = []
        var firstError = ""

        do {
            mine = try await API.shared.myFeedItems()
        } catch {
            firstError = error.localizedDescription
        }
        do {
            all = try await API.shared.feedItems()
        } catch {
            if firstError.isEmpty { firstError = error.localizedDescription }
        }

        let myId = app.me?.id ?? ""
        let mineFromAll = all.filter {
            $0.mine == true || (!myId.isEmpty && $0.author?.id == myId)
        }
        var seen = Set<String>()
        let allKnown = (mine + mineFromAll + all)
            .filter { seen.insert($0.id).inserted }
        works = allKnown
            .filter { $0.mine == true || (!myId.isEmpty && $0.author?.id == myId) }
            .sorted(by: newestFirst)
        likedWorks = allKnown
            .filter { $0.favorited == true }
            .sorted(by: newestFirst)
        social = try? await API.shared.feedSocial(userId: myId)

        if works.isEmpty, !firstError.isEmpty {
            loadError = firstError
        }
        let selectableIds = Set(
            visibleWorks
                .filter { canDeleteWork($0) }
                .map(\.id)
        )
        selectedWorkIds.formIntersection(selectableIds)
        if isManagingWorks && selectableIds.isEmpty {
            finishManagingWorks(animated: false)
        }
        loading = false
    }

    private func newestFirst(_ lhs: FeedItem, _ rhs: FeedItem) -> Bool {
        let left = lhs.createdAt ?? ""
        let right = rhs.createdAt ?? ""
        if left == right { return lhs.id > rhs.id }
        return left > right
    }

    private func isPrivate(_ item: FeedItem) -> Bool {
        let visibility = (item.visibility ?? "").lowercased()
        if !visibility.isEmpty { return visibility == "private" }
        let tag = ((item.tag ?? "") + " " + (item.desc ?? "")).lowercased()
        return tag.contains("private") || tag.contains("draft")
            || tag.contains("私密") || tag.contains("草稿")
    }

    private func metric(_ value: Int) -> String {
        let n = max(0, value)
        if n < 10_000 { return "\(n)" }
        let wan = Double(n) / 10_000
        return (wan >= 10 ? String(Int(wan.rounded())) : String(format: "%.1f", wan)) + "万"
    }

    private func workAccessibilityLabel(_ work: FeedItem) -> String {
        let caption = (work.desc ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let title = caption.isEmpty ? Tr("作品") : caption
        return title + "，" + Tr("\(work.likes ?? 0) 赞")
    }

    private func workAccessibilitySelection(_ work: FeedItem) -> String {
        guard isManagingWorks, canDeleteWork(work) else { return "" }
        return selectedWorkIds.contains(work.id) ? Tr("已选择") : Tr("未选择")
    }

    private func isWorkSelected(_ work: FeedItem) -> Bool {
        isManagingWorks
            && canDeleteWork(work)
            && selectedWorkIds.contains(work.id)
    }

    private func workTile(_ work: FeedItem) -> some View {
        ZStack(alignment: .topTrailing) {
            tile(work)
            if isManagingWorks && canDeleteWork(work) {
                workSelectionBadge(isSelected: selectedWorkIds.contains(work.id))
                    .padding(8)
            }
        }
        .overlay {
            if isWorkSelected(work) {
                RoundedRectangle(
                    cornerRadius: Metrics.tileCornerRadius,
                    style: .continuous
                )
                .stroke(
                    Color(uiColor: .systemBlue),
                    lineWidth: 2.4
                )
                .transition(.opacity)
            }
        }
        .animation(
            .interactiveSpring(
                response: 0.28,
                dampingFraction: 0.80,
                blendDuration: 0.03
            ),
            value: isWorkSelected(work)
        )
    }

    private func workSelectionBadge(isSelected: Bool) -> some View {
        ZStack {
            Circle()
                .fill(isSelected ? C.bubbleMine : Color.black.opacity(0.22))
            Circle()
                .stroke(Color.white.opacity(0.96), lineWidth: 1.5)
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.black)
            }
        }
        .frame(width: 24, height: 24)
        .shadow(color: Color.black.opacity(0.22), radius: 2.5, y: 1)
        .accessibilityHidden(true)
    }

    private func tile(_ w: FeedItem) -> some View {
        ZStack(alignment: .topTrailing) {
            ZStack(alignment: .bottomLeading) {
                FeedWorkThumbnail(item: w)

                LinearGradient(
                    colors: [.clear, .black.opacity(0.52)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                HStack(spacing: 3.5) {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 9, weight: .semibold))
                    Text(metric(w.likes ?? 0))
                        .font(.system(size: 10.5, weight: .semibold))
                }
                .foregroundColor(.white.opacity(0.94))
                .padding(.horizontal, 7)
                .padding(.bottom, 7)
            }

            if isPrivate(w) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 22, height: 22)
                    .background(.black.opacity(0.42), in: Circle())
                    .padding(6)
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: .topLeading
                    )
            }
        }
        .aspectRatio(Metrics.tileAspectRatio, contentMode: .fit)
        .background(Color.black)
        .clipShape(
            RoundedRectangle(
                cornerRadius: Metrics.tileCornerRadius,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: Metrics.tileCornerRadius,
                style: .continuous
            )
            .stroke(
                Color.white.opacity(scheme == .dark ? 0.10 : 0.30),
                lineWidth: 0.6
            )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.24 : 0.10),
            radius: 10,
            y: 5
        )
        .contentShape(
            RoundedRectangle(
                cornerRadius: Metrics.tileCornerRadius,
                style: .continuous
            )
        )
    }

    private func canDeleteWork(_ work: FeedItem) -> Bool {
        guard tab != 1 else { return false }
        let myId = app.me?.id ?? ""
        return work.mine == true
            || (!myId.isEmpty && work.author?.id == myId)
    }

    private var deleteActionTitle: String {
        let count = selectedWorkIds.count
        guard count > 0 else { return Tr("删除作品") }
        return String(format: Tr("删除 %d"), count)
    }

    private func beginManagingWorks() {
        guard tab != 1, !manageableWorks.isEmpty else { return }
        SystemHaptics.soft()
        selectedWorkIds.removeAll()
        withAnimation(.easeOut(duration: 0.16)) {
            isManagingWorks = true
        }
    }

    private func finishManagingWorks(animated: Bool = true) {
        guard !deletingWorks else { return }
        if animated {
            withAnimation(.easeOut(duration: 0.16)) {
                selectedWorkIds.removeAll()
                isManagingWorks = false
            }
        } else {
            selectedWorkIds.removeAll()
            isManagingWorks = false
        }
    }

    private func toggleWorkSelection(_ work: FeedItem) {
        guard !deletingWorks, canDeleteWork(work) else { return }
        if selectedWorkIds.contains(work.id) {
            selectedWorkIds.remove(work.id)
        } else {
            selectedWorkIds.insert(work.id)
        }
        SystemHaptics.selection()
    }

    private func deleteSelectedWorks() {
        guard !deletingWorks else { return }
        let targets = visibleWorks.filter {
            selectedWorkIds.contains($0.id) && canDeleteWork($0)
        }
        guard !targets.isEmpty else { return }
        deletingWorks = true
        Task { @MainActor in
            var removedIds = Set<String>()
            var failedIds = Set<String>()
            for work in targets {
                if await API.shared.feedDelete(work.id) {
                    removedIds.insert(work.id)
                } else {
                    failedIds.insert(work.id)
                }
            }
            if !removedIds.isEmpty {
                withAnimation(.easeOut(duration: 0.18)) {
                    works.removeAll { removedIds.contains($0.id) }
                    likedWorks.removeAll { removedIds.contains($0.id) }
                }
            }
            selectedWorkIds = failedIds
            deletingWorks = false
            if failedIds.isEmpty {
                finishManagingWorks(animated: false)
                SystemHaptics.success()
                app.show(Tr("作品已删除"))
            } else {
                SystemHaptics.error()
                app.show(Tr("作品删除失败，请重试"))
            }
            social = try? await API.shared.feedSocial(
                userId: app.me?.id ?? ""
            )
        }
    }
}

private struct FeedWorkThumbnail: View {
    let item: FeedItem

    @State private var fallback: UIImage?
    @State private var failed = false

    private var cacheKey: String {
        "feed-thumb-v2:" + item.id
    }

    var body: some View {
        ZStack {
            if let cover = item.cover, !cover.isEmpty {
                RemoteImage(path: cover, mode: .fill, maxSide: 420)
            } else if let fallback {
                Image(uiImage: fallback)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [Color(hex: 0x26282D), Color(hex: 0x101113)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Image(systemName: failed ? "video.slash.fill" : "play.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(.white.opacity(failed ? 0.34 : 0.72))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .task(id: item.id + "|" + (item.cover ?? "") + "|" + (item.video ?? "")) {
            guard (item.cover ?? "").isEmpty else { return }
            if let cached = ImageStore.shared.get(cacheKey) {
                fallback = cached
                return
            }
            if let disk = ImageStore.shared.diskRead(cacheKey),
               let cached = UIImage(data: disk) {
                ImageStore.shared.put(cacheKey, cached)
                fallback = cached
                return
            }
            guard let raw = [item.video, item.hls]
                    .compactMap({ $0 })
                    .first(where: { !$0.isEmpty }),
                  let url = API.shared.assetURL(raw) else {
                failed = true
                return
            }
            let maximumSize = CGSize(width: 420, height: 560)
            guard let image = await MediaTool.firstFrame(
                url,
                maximumSize: maximumSize
            ) else {
                failed = true
                return
            }
            ImageStore.shared.put(cacheKey, image)
            if let data = image.jpegData(compressionQuality: 0.86) {
                ImageStore.shared.diskWrite(cacheKey, data)
            }
            fallback = image
        }
    }
}

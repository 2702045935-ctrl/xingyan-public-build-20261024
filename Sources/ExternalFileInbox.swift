import SwiftUI
import UIKit
import Foundation
import UniformTypeIdentifiers

struct ExternalFileItem: Identifiable {
    let id = UUID()
    let name: String
    let local: URL
    let bytes: Int
}

final class ExternalFileInbox: ObservableObject {
    static let shared = ExternalFileInbox()

    @Published var files: [ExternalFileItem] = []
    @Published var present = false
    @Published var importing = false
    private var lastAcceptKey = ""
    private var lastAcceptAt = Date.distantPast

    private init() {}

    func accept(_ urls: [URL]) {
        let valid = urls.filter { $0.isFileURL }
        guard !valid.isEmpty else { return }

        let key = valid.map(\.path).joined(separator: "|")
        if key == lastAcceptKey && Date().timeIntervalSince(lastAcceptAt) < 1.5 { return }
        lastAcceptKey = key
        lastAcceptAt = Date()
        DispatchQueue.main.async { self.importing = true }

        DispatchQueue.global(qos: .userInitiated).async {
            var copied: [ExternalFileItem] = []
            let fm = FileManager.default
            let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("ExternalInbox", isDirectory: true)
            try? fm.createDirectory(at: base, withIntermediateDirectories: true)

            for source in valid {
                let scoped = source.startAccessingSecurityScopedResource()
                defer { if scoped { source.stopAccessingSecurityScopedResource() } }

                let name = Self.sourceName(source)
                var destination = base.appendingPathComponent(name)
                if fm.fileExists(atPath: destination.path) {
                    let stem = destination.deletingPathExtension().lastPathComponent
                    let ext = destination.pathExtension
                    destination = base.appendingPathComponent(
                        stem + "-" + String(Int(Date().timeIntervalSince1970)) + (ext.isEmpty ? "" : "." + ext))
                }
                do {
                    try fm.copyItem(at: source, to: destination)
                    let attrs = try? fm.attributesOfItem(atPath: destination.path)
                    let size = (attrs?[.size] as? NSNumber)?.intValue ?? 0
                    copied.append(ExternalFileItem(name: destination.lastPathComponent,
                                                   local: destination,
                                                   bytes: size))
                } catch {

                    if let data = try? Data(contentsOf: source), !data.isEmpty {
                        do {
                            try data.write(to: destination, options: .atomic)
                            copied.append(ExternalFileItem(name: destination.lastPathComponent,
                                                           local: destination,
                                                           bytes: data.count))
                        } catch {
                        }
                    }
                }
            }

            DispatchQueue.main.async {
                self.importing = false
                if copied.isEmpty { return }
                self.files.append(contentsOf: copied)
                self.present = true
            }
        }
    }

    func finish() {
        let old = files
        files = []
        present = false
        for item in old { try? FileManager.default.removeItem(at: item.local) }
    }

    func closeKeepingFiles() {
        present = false
    }

    private static func safeName(_ raw: String) -> String {
        let decoded = raw.removingPercentEncoding ?? raw
        let bad = CharacterSet(charactersIn: "/\\:")
        var name = decoded.components(separatedBy: bad).joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { name = "文件" }
        if name.count > 180 { name = String(name.prefix(180)) }
        return name
    }

    private static func sourceName(_ source: URL) -> String {
        let values = try? source.resourceValues(forKeys: [.nameKey, .typeIdentifierKey, .contentTypeKey])
        var name = values?.name ?? source.lastPathComponent
        if name.isEmpty { name = "文件" }
        if !name.contains("."), let type = values?.typeIdentifier,
           let ext = UTType(type)?.preferredFilenameExtension, !ext.isEmpty {
            name += "." + ext
        } else if !name.contains("."), let type = values?.contentType,
                  let ext = type.preferredFilenameExtension, !ext.isEmpty {
            name += "." + ext
        } else if !name.contains("."), !source.pathExtension.isEmpty {
            name += "." + source.pathExtension
        }
        return safeName(name)
    }
}

struct ExternalFileSendView: View {
    @EnvironmentObject private var app: AppState
    @EnvironmentObject private var inbox: ExternalFileInbox
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var query = ""
    @State private var selectedId = ""
    @State private var forwardExpanded = true
    @State private var favoriteBusy = false
    @State private var sending = false
    @State private var progress = ""
    @State private var transferFraction: Double = 0
    @State private var currentTransferName = ""
    @AppStorage("xingyan.externalInbox.autoClearAfterSend")
    private var autoClearAfterSend = true
    @State private var operationError = ""
    @State private var forwardScrollTick = 0
    @State private var filePreview: FilePreviewData?
    @State private var showShare = false
    @State private var showDrop = false

    private var chats: [Chat] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let rows = app.chats.filter {
            ($0.oaId ?? "").isEmpty && $0.oaDigest != true
        }
        guard !q.isEmpty else { return rows }
        return rows.filter { $0.name.lowercased().contains(q) }
    }

    private var contacts: [User] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let rows = app.contacts.filter {
            $0.id != app.me?.id && $0.block != true && $0.bot != true
        }
        guard !q.isEmpty else { return rows }
        return rows.filter { $0.name.lowercased().contains(q) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ShareSheetTheme.pageBackdrop(scheme)

                VStack(spacing: 0) {
                    NavBar(title: Tr("文件收件箱"),
                           back: nil,
                           titleColor: C.label,
                           backGlass: false,
                           floating: false,
                           titleGlass: false,
                           rightGlass: false) {
                        Button {
                            if !sending && !favoriteBusy { inbox.finish() }
                        } label: {
                            Text(Tr("取消"))
                                .font(pfStyled(size: 15.5, weight: .regular))
                                .foregroundStyle(sending || favoriteBusy
                                                 ? C.subLabel.opacity(0.48)
                                                 : C.label)
                                .frame(width: 52, height: 44)
                        }
                        .buttonStyle(FileInboxBarPressStyle())
                        .disabled(sending || favoriteBusy)
                        .accessibilityLabel(Tr("取消"))
                    }
                    .background(
                        ShareSheetTheme.chrome(scheme)
                            .ignoresSafeArea(edges: .top)
                    )
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(ShareSheetTheme.rule(scheme))
                            .frame(height: 0.5)
                    }

                    ScrollViewReader { proxy in
                        ScrollView(showsIndicators: false) {
                            LazyVStack(alignment: .leading, spacing: 0) {
                                fileStrip
                                    .padding(.top, 12)
                                actionRail
                                    .padding(.top, 18)
                                transferPreferences
                                    .padding(.top, 18)

                                if forwardExpanded {
                                    sectionHeader(Tr("转发给朋友"))
                                        .padding(.top, 18)
                                        .id("forward-targets")

                                    recipientSearchField
                                        .padding(.top, 6)

                                    recipientResults
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .onChange(of: forwardScrollTick) { _ in
                            withAnimation(.easeInOut(duration: 0.24)) {
                                proxy.scrollTo("forward-targets", anchor: .top)
                            }
                        }
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom) {
                sendDock
            }
            .task { if app.chats.isEmpty { await app.loadChats() } }
            .fullScreenCover(item: $filePreview) { f in
                FilePreviewSheet(name: f.name, local: f.local)
            }
            .sheet(isPresented: $showShare) {
                ShareSheet(items: inbox.files.map(\.local))
            }
            .fullScreenCover(isPresented: $showDrop) {
                FaceToFaceFileSheet(rows: [], avatar: app.me?.avatarPath ?? "",
                                    name: app.me?.name ?? "我", ink: C.label,
                                    mode: .host, initialFiles: inbox.files.map(\.local))
                    .environmentObject(app)
            }
        }
    }

    private var fileStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionHeader(
                Tr("文件"),
                detail: inbox.files.isEmpty
                    ? nil
                    : "\(inbox.files.count) " + Tr("个文件") + " · " + fileBytes
            )

            if inbox.files.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "doc")
                        .font(.system(size: 22, weight: .regular))
                        .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                        .frame(width: 42, height: 48)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(Tr("等待外部文件"))
                            .font(pf(16))
                            .foregroundStyle(ShareSheetTheme.ink(scheme))
                        Text(Tr("从系统分享打开的文件会显示在这里"))
                            .font(pf(12.5))
                            .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 70)
                .background(
                    ShareSheetTheme.card(scheme),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(inbox.files.enumerated()), id: \.element.id) { index, item in
                        Button {
                            SystemHaptics.selection()
                            filePreview = FilePreviewData(name: item.name, local: item.local)
                        } label: {
                            fileTile(item)
                        }
                        .buttonStyle(MenuPressStyle())
                        .accessibilityLabel(
                            Text(item.name + "，" + fileSize(item.bytes))
                        )

                        if index < inbox.files.count - 1 {
                            sectionDivider(inset: 68)
                        }
                    }
                }
                .background(ShareSheetTheme.card(scheme))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(ShareSheetTheme.rule(scheme).opacity(0.62), lineWidth: 0.5)
                }

                Text(fileTypeSummary)
                    .font(pf(11.5))
                    .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                    .lineLimit(1)
                    .padding(.horizontal, 4)
                    .padding(.top, 1)
            }
        }
    }

    private func fileTile(_ item: ExternalFileItem) -> some View {
        let look = FileKind.look(item.name)
        return HStack(spacing: 12) {
            VStack(spacing: 2) {
                Image(systemName: look.symbol)
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(look.color)
                Text(look.badge)
                    .font(pfExact(7, .bold))
                    .foregroundStyle(look.color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.62)
            }
            .frame(width: 42, height: 48)
            .background(
                Color.dyn(0xF4F4F6, 0x2C2C2E),
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(ShareSheetTheme.rule(scheme).opacity(0.55), lineWidth: 0.5)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(item.name)
                    .font(pf(16))
                    .foregroundStyle(ShareSheetTheme.ink(scheme))
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    Text(fileSize(item.bytes))
                    Text("·")
                    Text(look.badge.uppercased())
                }
                .font(pf(12.5))
                .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
            }
            Spacer(minLength: 6)
            Image(systemName: "chevron.right")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(ShareSheetTheme.secondaryInk(scheme).opacity(0.55))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(minHeight: 70)
        .contentShape(Rectangle())
    }

    private var actionRail: some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionHeader(Tr("操作"))
            VStack(spacing: 0) {
                Button {
                    SystemHaptics.selection()
                    previewFirstFile()
                } label: {
                    actionRow(
                        Tr("打开预览"),
                        detail: Tr("查看文件内容"),
                        symbol: "doc.text.magnifyingglass",
                        tint: ShareSheetTheme.wechatGreen,
                        busy: false,
                        disabled: favoriteBusy || sending || inbox.files.isEmpty
                    )
                }
                .buttonStyle(MenuPressStyle())

                sectionDivider(inset: 54)

                Button {
                    SystemHaptics.selection()
                    withAnimation(.easeInOut(duration: 0.24)) {
                        forwardExpanded = true
                    }
                    forwardScrollTick += 1
                } label: {
                    actionRow(
                        Tr("转发给朋友"),
                        detail: Tr("发送到会话或联系人"),
                        symbol: "paperplane",
                        tint: ShareSheetTheme.wechatGreen,
                        busy: false,
                        disabled: favoriteBusy || sending
                    )
                }
                .buttonStyle(MenuPressStyle())

                sectionDivider(inset: 54)

                Button {
                    SystemHaptics.selection()
                    favorite()
                } label: {
                    actionRow(
                        Tr("收藏"),
                        detail: Tr("保存到星言收藏"),
                        symbol: "star",
                        tint: OrbitTheme.gold,
                        busy: favoriteBusy,
                        disabled: favoriteBusy || sending || inbox.files.isEmpty
                    )
                }
                .buttonStyle(MenuPressStyle())

                sectionDivider(inset: 54)

                Menu {
                    Button {
                        showShare = true
                    } label: {
                        Label(Tr("系统分享"), systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showDrop = true
                    } label: {
                        Label(Tr("面对面快传"),
                              systemImage: "dot.radiowaves.left.and.right")
                    }
                } label: {
                    actionRow(
                        Tr("更多"),
                        detail: Tr("系统分享 · 面对面快传"),
                        symbol: "ellipsis",
                        tint: ShareSheetTheme.secondaryInk(scheme),
                        busy: false,
                        disabled: favoriteBusy || sending
                    )
                }
                .buttonStyle(.plain)
            }
            .background(ShareSheetTheme.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(ShareSheetTheme.rule(scheme).opacity(0.62), lineWidth: 0.5)
            }
            .disabled(favoriteBusy || sending)
        }
    }

    private var transferPreferences: some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionHeader(Tr("传输设置"))
            HStack(spacing: 12) {
                Image(systemName: "trash")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(ShareSheetTheme.wechatGreen)
                    .frame(width: 34, height: 34)
                    .background(
                        ShareSheetTheme.wechatGreen.opacity(0.11),
                        in: Circle()
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("发送后清理收件箱"))
                        .font(pf(15.5, .medium))
                        .foregroundStyle(ShareSheetTheme.ink(scheme))
                    Text(Tr("关闭后保留源文件，方便再次发送"))
                        .font(pf(12))
                        .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                Toggle("", isOn: $autoClearAfterSend)
                    .labelsHidden()
                    .tint(ShareSheetTheme.wechatGreen)
                    .accessibilityLabel(Tr("发送后清理收件箱"))
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 64)
            .background(ShareSheetTheme.card(scheme))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(
                        ShareSheetTheme.rule(scheme).opacity(0.62),
                        lineWidth: 0.5
                    )
            }
        }
    }

    private func actionRow(
        _ title: String,
        detail: String,
        symbol: String,
        tint: Color,
        busy: Bool,
        disabled: Bool
    ) -> some View {
        HStack(spacing: 12) {
            Group {
                if busy {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(tint)
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: 18.5, weight: .medium))
                        .foregroundStyle(tint)
                }
            }
            .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(pf(16))
                    .foregroundStyle(ShareSheetTheme.ink(scheme))
                    .lineLimit(1)
                Text(detail)
                    .font(pf(12.5))
                    .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Image(systemName: "chevron.right")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(ShareSheetTheme.secondaryInk(scheme).opacity(0.55))
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 58)
        .contentShape(Rectangle())
        .opacity(disabled && !busy ? 0.46 : 1)
    }

    @ViewBuilder
    private var recipientResults: some View {
        if !chats.isEmpty {
            sectionHeader(isSearching ? Tr("会话") : Tr("最近聊天"))
                .padding(.top, 12)

            ForEach(Array(chats.prefix(30).enumerated()), id: \.element.id) { index, chat in
                Button {
                    select("c:" + chat.id)
                } label: {
                    recipientRow(
                        name: chat.name,
                        subtitle: chatSubtitle(chat),
                        avatar: chat.avatar ?? "",
                        isGroup: chat.type == "group",
                        selected: isSelected(chat.id),
                        badge: chatBadge(chat)
                    )
                    .background(
                        ShareSheetTheme.card(scheme),
                        in: InboxGroupRowShape(
                            roundedTop: index == 0,
                            roundedBottom: index == min(30, chats.count) - 1
                        )
                    )
                    .overlay(alignment: .bottom) {
                        if index < min(30, chats.count) - 1 {
                            sectionDivider(inset: 74)
                        }
                    }
                }
                .buttonStyle(MenuPressStyle())
                .accessibilityLabel(Text(chat.name))
            }
        }

        if !contacts.isEmpty {
            sectionHeader(Tr("联系人"))
                .padding(.top, chats.isEmpty ? 12 : 16)

            ForEach(Array(contacts.prefix(80).enumerated()), id: \.element.id) { index, user in
                Button {
                    select("u:" + user.id)
                } label: {
                    recipientRow(
                        name: user.name,
                        subtitle: contactSubtitle(user),
                        avatar: user.avatarPath,
                        isGroup: false,
                        selected: isSelected(user.id),
                        badge: user.online == true ? Tr("在线") : nil
                    )
                    .background(
                        ShareSheetTheme.card(scheme),
                        in: InboxGroupRowShape(
                            roundedTop: index == 0,
                            roundedBottom: index == min(80, contacts.count) - 1
                        )
                    )
                    .overlay(alignment: .bottom) {
                        if index < min(80, contacts.count) - 1 {
                            sectionDivider(inset: 74)
                        }
                    }
                }
                .buttonStyle(MenuPressStyle())
                .accessibilityLabel(Text(user.name))
            }
        }

        if chats.isEmpty && contacts.isEmpty {
            VStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(ShareSheetTheme.secondaryInk(scheme).opacity(0.72))
                Text(isSearching
                     ? Tr("没有匹配的会话或联系人")
                     : Tr("暂无可转发的会话或联系人"))
                    .font(pf(14))
                    .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 44)
            .background(
                ShareSheetTheme.card(scheme),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .padding(.top, 12)
        }
    }

    private var recipientSearchField: some View {
        HStack(spacing: 7) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))

            TextField(
                "",
                text: $query,
                prompt: Text(Tr("搜索会话或联系人"))
                    .foregroundColor(ShareSheetTheme.secondaryInk(scheme))
            )
            .font(pf(15))
            .foregroundStyle(ShareSheetTheme.ink(scheme))
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .submitLabel(.search)

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(C.searchIcon2)
                        .frame(width: 28, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(FileInboxBarPressStyle())
                .accessibilityLabel(Tr("清除"))
            }
        }
        .padding(.leading, 11)
        .padding(.trailing, query.isEmpty ? 11 : 1)
        .frame(height: 36)
        .background(
            C.searchBg,
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
    }

    private func recipientRow(
        name: String,
        subtitle: String,
        avatar: String,
        isGroup: Bool,
        selected: Bool,
        badge: String?
    ) -> some View {
        HStack(spacing: 12) {
            Avatar(
                path: avatar,
                size: 46,
                radius: isGroup ? 10 : 23,
                circle: !isGroup,
                group: isGroup,
                fallbackName: name
            )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(name)
                        .font(pf(16))
                        .foregroundStyle(ShareSheetTheme.ink(scheme))
                        .lineLimit(1)
                    if let badge, !badge.isEmpty {
                        Text(badge)
                            .font(pf(12))
                            .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                            .lineLimit(1)
                    }
                }
                Text(subtitle)
                    .font(pf(12.5))
                    .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            SelectionCheck(
                selected: selected,
                size: 22,
                tint: ShareSheetTheme.wechatGreen
            )
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 66)
        .contentShape(Rectangle())
    }

    private func sectionHeader(_ title: String, detail: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(pf(13))
                .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
            Spacer(minLength: 8)
            if let detail, !detail.isEmpty {
                Text(detail)
                    .font(pf(12.5))
                    .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 4)
        .frame(minHeight: 24, alignment: .bottom)
    }

    private func sectionDivider(inset: CGFloat) -> some View {
        Rectangle()
            .fill(ShareSheetTheme.rule(scheme))
            .frame(height: 0.5)
            .padding(.leading, inset)
    }

    private var sendDock: some View {
        VStack(spacing: 8) {
            if sending || favoriteBusy {
                VStack(spacing: 5) {
                    HStack(spacing: 7) {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(ShareSheetTheme.wechatGreen)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(
                                currentTransferName.isEmpty
                                    ? progress
                                    : currentTransferName
                            )
                            .font(pf(12.5, .medium))
                            .foregroundStyle(ShareSheetTheme.ink(scheme))
                            .lineLimit(1)
                            .truncationMode(.middle)
                            if !currentTransferName.isEmpty,
                               !progress.isEmpty {
                                Text(progress)
                                    .font(pf(10.5))
                                    .foregroundStyle(
                                        ShareSheetTheme.secondaryInk(scheme)
                                    )
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 0)
                        Text("\(Int(min(1, max(0, transferFraction)) * 100))%")
                            .font(pf(12, .medium))
                            .monospacedDigit()
                            .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                    }
                    FileUploadProgressBar(progress: transferFraction,
                                          tint: FileTransferVisual.highlightBlue,
                                          height: 3)
                }
            }

            if !operationError.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(C.red)
                        .padding(.top, 1)
                    Text(operationError)
                        .font(pf(12.5))
                        .foregroundStyle(C.red)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 6)
                    Button {
                        operationError = ""
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                            .frame(width: 26, height: 26)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(FileInboxBarPressStyle())
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(C.red.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(selectedId.isEmpty
                         ? Tr("选择接收人")
                         : Tr("发送给") + " " + selectedName)
                        .font(pf(15.5, .medium))
                        .foregroundStyle(ShareSheetTheme.ink(scheme))
                        .lineLimit(1)
                    Text(selectedId.isEmpty
                         ? Tr("从上方选择朋友或会话")
                         : fileBytes + " · " + Tr("保留原格式"))
                        .font(pf(12))
                        .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Button {
                    SystemHaptics.selection()
                    send()
                } label: {
                    HStack(spacing: 6) {
                        if sending {
                            ProgressView()
                                .controlSize(.mini)
                                .tint(.white)
                        }
                        Text(sending ? Tr("发送中") : Tr("发送"))
                            .font(pf(16, .semibold))
                    }
                    .foregroundStyle(canSend || sending
                                     ? Color.white
                                     : ShareSheetTheme.secondaryInk(scheme))
                    .frame(width: 86, height: 40)
                    .background(
                        canSend || sending
                            ? ShareSheetTheme.wechatGreen
                            : C.controlSurface,
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                    )
                }
                .buttonStyle(FileInboxPrimaryPressStyle())
                .disabled(selectedId.isEmpty || sending || favoriteBusy)
                .accessibilityLabel(Text(sending ? Tr("发送中") : Tr("发送")))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, max(8, L.safeBottom * 0.32))
        .background(
            ShareSheetTheme.chrome(scheme)
                .ignoresSafeArea(edges: .bottom)
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(ShareSheetTheme.rule(scheme))
                .frame(height: 0.5)
        }
        .animation(.easeOut(duration: 0.16), value: sending)
        .animation(.easeOut(duration: 0.16), value: favoriteBusy)
    }

    private var canSend: Bool {
        !selectedId.isEmpty && !sending && !favoriteBusy
    }

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var selectedName: String {
        if selectedId.hasPrefix("c:"),
           let chat = app.chats.first(where: { $0.id == String(selectedId.dropFirst(2)) }) {
            return chat.name
        }
        if selectedId.hasPrefix("u:"),
           let user = app.contacts.first(where: { $0.id == String(selectedId.dropFirst(2)) }) {
            return user.name
        }
        return Tr("选择一个朋友")
    }

    private func select(_ value: String) {
        SystemHaptics.selection()
        withAnimation(.easeOut(duration: 0.16)) {
            selectedId = value
        }
    }

    private func chatSubtitle(_ chat: Chat) -> String {
        let preview = (chat.lastMessage?.preview ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !preview.isEmpty { return preview }
        return chat.type == "group" ? Tr("群聊会话") : Tr("最近联系")
    }

    private func chatBadge(_ chat: Chat) -> String? {
        if chat.type == "group", let count = chat.memberCount, count > 0 {
            return "\(count)" + Tr("人")
        }
        return nil
    }

    private func contactSubtitle(_ user: User) -> String {
        let username = (user.username ?? "").trimmingCharacters(in: .whitespaces)
        if !username.isEmpty { return "@" + username }
        let mood = (user.moodText ?? "").trimmingCharacters(in: .whitespaces)
        return mood.isEmpty ? Tr("星言好友") : mood
    }

    private func fileSize(_ bytes: Int) -> String {
        if bytes < 1024 * 1024 { return String(format: "%.1f KB", Double(bytes) / 1024.0) }
        return String(format: "%.1f MB", Double(bytes) / 1024.0 / 1024.0)
    }

    private var fileBytes: String {
        let total = inbox.files.reduce(0) { $0 + $1.bytes }
        if total <= 0 { return Tr("准备发送") }
        if total < 1024 * 1024 { return String(format: "%.1f KB", Double(total) / 1024.0) }
        return String(format: "%.1f MB", Double(total) / 1024.0 / 1024.0)
    }

    private var fileTypeSummary: String {
        guard !inbox.files.isEmpty else { return Tr("等待外部文件") }
        var order: [String] = []
        var counts: [String: Int] = [:]
        for item in inbox.files {
            let badge = FileKind.look(item.name).badge.uppercased()
            if counts[badge] == nil { order.append(badge) }
            counts[badge, default: 0] += 1
        }
        return order.prefix(3).map {
            "\($0) \(counts[$0] ?? 0)"
        }.joined(separator: "  ·  ")
    }

    private func previewFirstFile() {
        guard let first = inbox.files.first else { return }
        filePreview = FilePreviewData(name: first.name, local: first.local)
    }

    private func isSelected(_ id: String) -> Bool {
        selectedId == "c:" + id || selectedId == "u:" + id
    }

    private func send() {
        guard !selectedId.isEmpty, !inbox.files.isEmpty else { return }
        operationError = ""
        sending = true
        transferFraction = 0.01
        Task {
            let chat: Chat?
            if selectedId.hasPrefix("u:") {
                chat = try? await API.shared.directChat(userId: String(selectedId.dropFirst(2)))
            } else {
                let id = selectedId.hasPrefix("c:") ? String(selectedId.dropFirst(2)) : selectedId
                chat = app.chats.first { $0.id == id }
            }
            guard let chat else {
                sending = false
                operationError = Tr("这个朋友暂时无法创建会话")
                return
            }
            var done = 0
            let count = max(1, inbox.files.count)
            for (index, item) in inbox.files.enumerated() {
                currentTransferName = item.name
                progress = FileUploadUX.batchUploading(done + 1,
                                                       of: inbox.files.count)
                let bytes = (try? item.local.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                if FileUploadUX.exceedsLimit(bytes) {
                    operationError = FileUploadUX.limitMessage
                    break
                }
                guard bytes > 0 else { continue }
                do {
                    let uploadedURL = try await uploadItem(item) { fraction in
                        DispatchQueue.main.async {
                            transferFraction = min(1, (Double(index) + fraction) / Double(count))
                        }
                    }
                    transferFraction = min(1, Double(index + 1) / Double(count))
                    let contentObject: [String: Any] = [
                        "url": uploadedURL,
                        "name": item.name,
                        "bytes": bytes,
                        "mime": UTType(filenameExtension: item.local.pathExtension)?.preferredMIMEType
                            ?? "application/octet-stream"
                    ]
                    let body = try JSONSerialization.data(withJSONObject: contentObject, options: [])
                    let content = String(data: body, encoding: .utf8) ?? "{\"url\":\"\(uploadedURL)\"}"
                    _ = try await API.shared.send(chatId: chat.id, kind: "file", content: content)
                    done += 1
                } catch {
                    operationError = FileUploadUX.failure(
                        (error as? APIError)?.errorDescription ?? ""
                    )
                    break
                }
            }
            sending = false
            transferFraction = 0
            currentTransferName = ""
            if operationError.isEmpty && done > 0 {
                await app.loadChats()
                if autoClearAfterSend {
                    inbox.finish()
                } else {
                    inbox.closeKeepingFiles()
                }
                dismiss()
            }
        }
    }

    private func favorite() {
        guard !inbox.files.isEmpty else { return }
        operationError = ""
        favoriteBusy = true
        transferFraction = 0.01
        Task {
            var saved: [(name: String, content: String)] = []
            var done = 0
            let count = max(1, inbox.files.count)
            for (index, item) in inbox.files.enumerated() {
                progress = Tr("正在收藏") + " \(done + 1)/\(inbox.files.count)"
                let bytes = (try? item.local.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                if FileUploadUX.exceedsLimit(bytes) {
                    operationError = FileUploadUX.limitMessage
                    break
                }
                guard bytes > 0 else { continue }
                do {
                    let uploadedURL = try await uploadItem(item) { fraction in
                        DispatchQueue.main.async {
                            transferFraction = min(1, (Double(index) + fraction) / Double(count))
                        }
                    }
                    transferFraction = min(1, Double(index + 1) / Double(count))
                    let body = try JSONSerialization.data(withJSONObject: [
                        "url": uploadedURL,
                        "name": item.name,
                        "bytes": bytes,
                        "mime": UTType(filenameExtension: item.local.pathExtension)?.preferredMIMEType
                            ?? "application/octet-stream"
                    ], options: [])
                    saved.append((name: item.name,
                                  content: String(data: body, encoding: .utf8) ?? "{\"url\":\"\(uploadedURL)\"}"))
                    done += 1
                } catch {
                    operationError = FileUploadUX.failure(
                        (error as? APIError)?.errorDescription ?? ""
                    )
                    break
                }
            }
            if operationError.isEmpty && done > 0 {
                var allOK = true
                for file in saved {
                    let ok = await API.shared.addFavorite(kind: "file",
                                                          content: file.content,
                                                          title: file.name,
                                                          from: "外部文件")
                    allOK = allOK && ok
                }
                if allOK {
                    app.show(Tr("已收藏"))
                    inbox.finish()
                    dismiss()
                } else {
                    operationError = Tr("保存没有完成，请返回后重试")
                }
            }
            favoriteBusy = false
            transferFraction = 0
        }
    }

    private func uploadItem(_ item: ExternalFileItem,
                            onProgress: @escaping (Double) -> Void) async throws -> String {
        try await API.shared.uploadBinaryFile(
            item.local, mime: "application/octet-stream",
            skipTranscode: true, onProgress: onProgress)
    }
}

private struct FileInboxBarPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.96,
                opacity: 0.55
            )
    }
}

private struct FileInboxPrimaryPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.97,
                opacity: 0.88
            )
    }
}

private struct InboxGroupRowShape: Shape {
    let roundedTop: Bool
    let roundedBottom: Bool
    var radius: CGFloat = 12

    func path(in rect: CGRect) -> Path {
        var corners: UIRectCorner = []
        if roundedTop {
            corners.formUnion([.topLeft, .topRight])
        }
        if roundedBottom {
            corners.formUnion([.bottomLeft, .bottomRight])
        }
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

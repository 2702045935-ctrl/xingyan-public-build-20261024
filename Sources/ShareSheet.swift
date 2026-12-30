import SwiftUI
import UIKit

enum ShareBrand: String, CaseIterable, Identifiable {
    case wechat
    case qq
    case xiaohongshu
    case douyin

    var id: String { rawValue }

    var label: String {
        switch self {
        case .wechat: return "微信"
        case .qq: return "QQ"
        case .xiaohongshu: return "小红书"
        case .douyin: return "抖音"
        }
    }

    var scheme: String {
        switch self {
        case .wechat: return "weixin://"
        case .qq: return "mqq://"
        case .xiaohongshu: return "xhsdiscover://"
        case .douyin: return "snssdk1128://"
        }
    }
}

enum ShareBrandAction {
    @discardableResult
    static func open(_ brand: ShareBrand, text: String?, image: UIImage? = nil) -> Bool {
        if let image {
            UIPasteboard.general.image = image
        } else if let text, !text.isEmpty {
            UIPasteboard.general.string = text
        }
        guard let url = URL(string: brand.scheme),
              UIApplication.shared.canOpenURL(url) else {
            return false
        }
        UIApplication.shared.open(url)
        return true
    }
}

struct ShareBrandIcon: View {
    let brand: ShareBrand
    var size: CGFloat = 54

    var body: some View {
        ZStack {
            switch brand {
            case .wechat:
                RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x29D268), Color(hex: 0x07B84D)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                ZStack {
                    Image(systemName: "message.fill")
                        .font(.system(size: size * 0.38, weight: .bold))
                        .foregroundStyle(.white)
                        .offset(x: -size * 0.045, y: size * 0.035)
                    Circle()
                        .fill(Color(hex: 0x18B955))
                        .frame(width: size * 0.06, height: size * 0.06)
                        .offset(x: -size * 0.085, y: size * 0.032)
                }
            case .qq:
                RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0x26C9FF), Color(hex: 0x0798E9)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Text("QQ")
                    .font(.system(size: size * 0.31,
                                  weight: .black,
                                  design: .rounded))
                    .italic()
                    .foregroundStyle(.white)
                    .shadow(color: Color.black.opacity(0.12),
                            radius: 1.2, y: 0.8)
            case .xiaohongshu:
                RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xFF334E), Color(hex: 0xFF1838)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                VStack(spacing: -size * 0.025) {
                    Text("RED")
                        .font(.system(size: size * 0.24,
                                      weight: .black,
                                      design: .rounded))
                        .tracking(size * 0.015)
                    Text("NOTE")
                        .font(.system(size: size * 0.09,
                                      weight: .bold,
                                      design: .rounded))
                        .tracking(size * 0.02)
                }
                .foregroundStyle(.white)
            case .douyin:
                RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)
                    .fill(Color(hex: 0x101014))
                Image(systemName: "music.note")
                    .font(.system(size: size * 0.47, weight: .black))
                    .foregroundStyle(Color(hex: 0x25F4EE))
                    .offset(x: -size * 0.022, y: size * 0.018)
                Image(systemName: "music.note")
                    .font(.system(size: size * 0.47, weight: .black))
                    .foregroundStyle(Color(hex: 0xFE2C55))
                    .offset(x: size * 0.022, y: -size * 0.018)
                Image(systemName: "music.note")
                    .font(.system(size: size * 0.47, weight: .black))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.23, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.23, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 0.7)
        }
        .accessibilityHidden(true)
    }
}

struct ShareBrandRail: View {
    @Environment(\.colorScheme) private var scheme
    let onTap: (ShareBrand) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Tr("发送给好友"))
                .font(pf(12, .semibold))
                .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))

            HStack(alignment: .top, spacing: 0) {
                ForEach(ShareBrand.allCases) { brand in
                    Button {
                        UISelectionFeedbackGenerator().selectionChanged()
                        onTap(brand)
                    } label: {
                        VStack(spacing: 7) {
                            ShareBrandIcon(brand: brand, size: 50)
                                .shadow(color: Color.black.opacity(scheme == .dark ? 0.28 : 0.10),
                                        radius: 8, y: 4)
                            Text(Tr(brand.label))
                                .font(pf(11.5, .medium))
                                .foregroundStyle(ShareSheetTheme.ink(scheme))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(ShareBrandPressStyle())
                    .accessibilityLabel(Tr("分享到") + Tr(brand.label))
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 12)
            .background {
                ZStack {
                    NativeMediaGlassSurface(
                        shape: AnyShape(
                            RoundedRectangle(cornerRadius: 18,
                                             style: .continuous)
                        ),
                        interactive: true,
                        showsEdge: false
                    )
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(C.floatingSurface.opacity(scheme == .dark
                                                       ? 0.30 : 0.40))
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.primary.opacity(scheme == .dark ? 0.12 : 0.07),
                            lineWidth: 0.6)
            }
        }
    }
}

private struct ShareBrandPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion ? 1 : (configuration.isPressed ? 0.93 : 1))
            .opacity(configuration.isPressed ? 0.78 : 1)
            .brightness(configuration.isPressed ? 0.035 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.10),
                       value: configuration.isPressed)
    }
}

struct ShareFile: Identifiable {
    let id = UUID()
    let url: URL
}

/// Shared visual language for every outbound share surface in the app.
/// It mirrors 发起群聊: quiet page chrome, grouped sections, flat rows and
/// one jade primary action.
enum ShareSheetTheme {
    static let wechatGreen = Color.dyn(0x07C160, 0x2ABE72)
    static var accent: Color { GroupInviteVisual.accent }
    static var secondaryAccent: Color { Color.dyn(0x576B95, 0x7D90A9) }

    static func page(_ scheme: ColorScheme) -> Color {
        C.pageBg
    }

    @ViewBuilder
    static func pageBackdrop(_ scheme: ColorScheme) -> some View {
        page(scheme).ignoresSafeArea()
    }

    static func card(_ scheme: ColorScheme) -> Color {
        C.cardBg
    }

    static func chrome(_ scheme: ColorScheme) -> Color {
        C.chrome
    }

    static func rule(_ scheme: ColorScheme) -> Color {
        C.hairline
    }

    static func ink(_ scheme: ColorScheme) -> Color {
        C.label
    }

    static func secondaryInk(_ scheme: ColorScheme) -> Color {
        C.subLabel
    }
}

extension View {
    @ViewBuilder
    func shareSheetTranslucentBackground() -> some View {
        if #available(iOS 16.4, *) {
            presentationBackground(C.pageBg)
                .presentationCornerRadius(20)
        } else {
            self
        }
    }
}

struct SharePreviewCard<Content: View>: View {
    let content: Content
    @Environment(\.colorScheme) private var scheme

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(14)
            .background(
                C.cardBg,
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        C.hairline.opacity(scheme == .dark ? 0.72 : 0.90),
                        lineWidth: 0.6
                    )
            }
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.18 : 0.04),
                radius: 10,
                y: 3
            )
    }
}

extension View {
    func shareGroupedSurface() -> some View {
        self
            .background(
                C.cardBg,
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(C.hairline.opacity(0.76), lineWidth: 0.6)
            }
            .clipShape(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
    }
}

struct ShareActionGroup<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .shareGroupedSurface()
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }
}

struct ShareTopBar: View {
    let title: String
    let onCancel: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            Text(Tr(title))
                .font(systemTextFont(
                    17,
                    .semibold,
                    relativeTo: .headline
                ))
                .foregroundStyle(ShareSheetTheme.ink(scheme))

            HStack(spacing: 0) {
                Button(action: onCancel) {
                    Text(Tr("取消"))
                        .font(systemTextFont(
                            16,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(Color(uiColor: .systemBlue))
                        .frame(
                            minWidth: 54,
                            minHeight: 36,
                            alignment: .leading
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle(scale: 0.96))
                .accessibilityLabel(Tr("取消"))

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
        }
        .frame(height: 48)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Rectangle()),
                interactive: false,
                showsEdge: false,
                tint: scheme == .dark
                    ? Color.black.opacity(0.24)
                    : nil
            )
            .ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(ShareSheetTheme.rule(scheme).opacity(0.55))
                .frame(height: 0.5)
        }
    }
}

struct ShareSectionHeader: View {
    let title: String

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 0) {
            Text(Tr(title))
                .font(systemTextFont(
                    13,
                    .semibold,
                    relativeTo: .footnote
                ))
                .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .frame(height: 30)
        .background(Color.clear)
    }
}

struct ShareActionRow: View {
    let title: String
    var subtitle: String? = nil
    let symbol: String
    var tint: Color? = nil
    var busy: Bool = false
    var completed: Bool = false
    var showsChevron: Bool = true
    var showsDivider: Bool = true
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    private var resolvedTint: Color {
        if completed { return GroupInviteVisual.accent }
        return tint ?? ShareSheetTheme.secondaryInk(scheme)
    }

    var body: some View {
        Button {
            guard !busy else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(
                            resolvedTint.opacity(
                                scheme == .dark ? 0.20 : 0.11
                            )
                        )
                    if busy {
                        ProgressView()
                            .controlSize(.mini)
                            .tint(resolvedTint)
                    } else {
                        Image(systemName: symbol)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(resolvedTint)
                    }
                }
                .frame(width: 32, height: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr(title))
                        .font(systemTextFont(
                            16,
                            .regular,
                            relativeTo: .body
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    if let subtitle, !subtitle.isEmpty {
                        Text(Tr(subtitle))
                            .font(systemTextFont(
                                12,
                                .regular,
                                relativeTo: .caption1
                            ))
                            .foregroundStyle(C.subLabel)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                if completed {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(GroupInviteVisual.accent)
                        .frame(width: 22, height: 22)
                } else if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(C.subLabel.opacity(0.68))
                }
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(Color.clear)
            .overlay(alignment: .bottom) {
                if showsDivider {
                    Rectangle()
                        .fill(ShareSheetTheme.rule(scheme).opacity(0.72))
                        .frame(height: 0.5)
                        .padding(.leading, 60)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuPressStyle())
        .disabled(busy)
        .accessibilityLabel(Text(Tr(title)))
    }
}

struct ShareActionTile: View {
    let title: String
    let subtitle: String?
    let symbol: String
    let tint: Color
    let busy: Bool
    let action: () -> Void

    init(title: String,
         subtitle: String? = nil,
         symbol: String,
         tint: Color,
         busy: Bool = false,
         action: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.symbol = symbol
        self.tint = tint
        self.busy = busy
        self.action = action
    }

    var body: some View {
        Button {
            if !busy { action() }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(tint)
                    if busy {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.76)
                    } else {
                        Image(systemName: symbol)
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: 52, height: 52)
                Text(Tr(title))
                    .font(pf(11.5, .medium))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(ShareGlassPressStyle())
        .disabled(busy)
    }
}

private struct ShareGlassPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? 0.025 : 0)
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.95,
                opacity: 0.88
            )
    }
}

struct ShareSheet: View {
    let items: [Any]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var copied = false
    @State private var saved = false
    @State private var favorited = false
    @State private var preparingForward = false
    @State private var showForward = false
    @State private var forwardPayload: [ForwardItem] = []
    @State private var fetchedLinkTitle: String?

    private var image: UIImage? {
        for item in items {
            if let value = item as? UIImage { return value }
            if let data = item as? Data, let value = UIImage(data: data) { return value }
            if let url = item as? URL,
               url.isFileURL,
               let value = UIImage(contentsOfFile: url.path) {
                return value
            }
        }
        return nil
    }

    private var remoteImageURL: URL? {
        for item in items {
            guard let url = item as? URL, !url.isFileURL else { continue }
            let ext = url.pathExtension.lowercased()
            if ["jpg", "jpeg", "png", "heic", "webp", "gif"].contains(ext) {
                return url
            }
        }
        return nil
    }

    private var shareURL: URL? {
        for item in items {
            if let url = item as? URL { return url }
            if let text = item as? String,
               let url = URL(string: text.trimmingCharacters(in: .whitespacesAndNewlines)),
               ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
                return url
            }
        }
        return nil
    }

    private var primaryText: String {
        for item in items {
            if let text = item as? String,
               !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return readableShareText(text)
            }
            if let url = item as? URL {
                if ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
                    return fetchedLinkTitle ?? Tr("网页内容")
                }
                return url.lastPathComponent
            }
        }
        return Tr("来自星言的内容")
    }

    private func readableShareText(_ raw: String) -> String {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: text),
              ["http", "https"].contains(url.scheme?.lowercased() ?? "") else {
            return text
        }
        return fetchedLinkTitle ?? Tr("网页内容")
    }

    private func readableHost(_ url: URL) -> String? {
        guard let host = url.host, !host.isEmpty else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    private var previewTitle: String {
        if image != nil || remoteImageURL != nil { return Tr("图片") }
        guard let url = shareURL else { return Tr("文字内容") }
        let ext = url.pathExtension.lowercased()
        if ["mp4", "mov", "m4v", "webm"].contains(ext) { return Tr("视频") }
        if !ext.isEmpty { return Tr("文件") }
        return Tr("链接")
    }

    private var previewSymbol: String {
        if image != nil || remoteImageURL != nil { return "photo.on.rectangle.angled" }
        if previewTitle == Tr("视频") { return "play.rectangle.fill" }
        if previewTitle == Tr("文件") { return "doc.fill" }
        if shareURL != nil { return "link" }
        return "text.quote"
    }

    private var copyText: String? {
        if let shareURL { return shareURL.absoluteString }
        return items.compactMap { $0 as? String }.first
    }

    private var favoriteText: String? {
        if let copyText { return copyText }
        return items.compactMap { $0 as? String }.first {
            !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            ShareTopBar(title: "分享到") { dismiss() }
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    preview
                        .padding(.horizontal, 16)
                        .padding(.top, 10)
                        .padding(.bottom, 14)
                    ShareSectionHeader(title: "分享")
                    ShareActionGroup {
                        shareRows
                    }
                    ShareSectionHeader(title: "其他")
                    ShareActionGroup {
                        quickRows
                    }
                }
                .padding(.bottom, max(18, L.safeBottom))
            }
        }
        .background(ShareSheetTheme.pageBackdrop(scheme).ignoresSafeArea())
        .presentationDragIndicator(.hidden)
        .presentationDetents([.fraction(0.64), .large])
        .sheet(isPresented: $showForward) {
            ForwardPickerView(items: forwardPayload) {
                dismiss()
            }
        }
        .task(id: shareURL?.absoluteString) {
            await loadLinkMetadata()
        }
    }

    private var preview: some View {
        SharePreviewCard {
            HStack(spacing: 13) {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        ))
                } else if let remoteImageURL {
                    AsyncImage(url: remoteImageURL) { phase in
                        if let value = phase.image {
                            value.resizable().scaledToFill()
                        } else {
                            previewPlaceholder
                        }
                    }
                    .frame(width: 56, height: 56)
                    .clipShape(RoundedRectangle(
                        cornerRadius: 14,
                        style: .continuous
                    ))
                } else {
                    previewPlaceholder
                        .frame(width: 56, height: 56)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text(primaryText)
                        .font(systemTextFont(
                            16,
                            .semibold,
                            relativeTo: .headline
                        ))
                        .foregroundStyle(ShareSheetTheme.ink(scheme))
                        .lineLimit(2)
                    Text(previewTitle
                         + (shareURL.flatMap(readableHost).map { " · " + $0 } ?? ""))
                        .font(systemTextFont(
                            12.5,
                            .regular,
                            relativeTo: .footnote
                        ))
                        .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var previewPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(C.controlSurface)
            Image(systemName: previewSymbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(C.subLabel)
        }
    }

    @ViewBuilder
    private var shareRows: some View {
        ShareActionRow(
            title: "发送给朋友",
            symbol: "message.fill",
            tint: GroupInviteVisual.accent,
            busy: preparingForward
        ) {
            prepareForward()
        }

        ShareActionRow(
            title: "更多",
            subtitle: "系统分享",
            symbol: "square.and.arrow.up",
            showsDivider: false
        ) {
            presentSystemShare()
        }
    }

    @ViewBuilder
    private var quickRows: some View {
        ShareActionRow(
            title: favorited ? "已收藏" : "收藏",
            symbol: favorited ? "star.fill" : "star",
            completed: favorited,
            showsChevron: !favorited,
            showsDivider: copyText != nil || image != nil
        ) {
            favoriteContent()
        }

        if copyText != nil {
            ShareActionRow(
                title: copied ? "已复制" : "复制内容",
                symbol: "doc.on.doc",
                completed: copied,
                showsChevron: !copied,
                showsDivider: image != nil
            ) {
                UIPasteboard.general.string = copyText
                withAnimation(.easeOut(duration: 0.16)) { copied = true }
                SystemHaptics.success()
            }
        }

        if image != nil {
            ShareActionRow(
                title: saved ? "已保存" : "保存图片",
                symbol: "arrow.down.to.line.compact",
                completed: saved,
                showsChevron: !saved,
                showsDivider: false
            ) {
                guard let image else { return }
                UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                withAnimation(.easeOut(duration: 0.16)) { saved = true }
                SystemHaptics.success()
            }
        }
    }

    private var directForwardItems: [ForwardItem] {
        items.compactMap { item in
            if let raw = item as? String {
                let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else { return nil }
                if let url = URL(string: text),
                   ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
                    return ForwardItem(kind: "link", content: text)
                }
                return ForwardItem(kind: "text", content: text)
            }
            if let url = item as? URL,
               !url.isFileURL,
               ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
                return ForwardItem(kind: "link", content: url.absoluteString)
            }
            return nil
        }
    }

    private func prepareForward() {
        guard !preparingForward else { return }
        if let image {
            preparingForward = true
            Task {
                var uploaded = ""
                do {
                    uploaded = try await API.shared.upload(image: image)
                } catch {
                    uploaded = ""
                }
                await MainActor.run {
                    preparingForward = false
                    guard !uploaded.isEmpty else {
                        presentSystemShare()
                        return
                    }
                    forwardPayload = [
                        ForwardItem(kind: "image", content: uploaded)
                    ]
                    showForward = true
                }
            }
            return
        }
        let payload = directForwardItems
        guard !payload.isEmpty else {
            presentSystemShare()
            return
        }
        forwardPayload = payload
        showForward = true
    }

    private func favoriteContent() {
        guard !favorited else { return }
        Task {
            var ok = false
            if let image {
                if let uploaded = try? await API.shared.upload(image: image) {
                    ok = await API.shared.addFavorite(
                        kind: "text",
                        content: "[图]" + uploaded,
                        title: Tr("图片"),
                        from: Tr("分享")
                    )
                }
            } else if let content = favoriteText {
                ok = await API.shared.addFavorite(
                    kind: "text",
                    content: content,
                    title: previewTitle,
                    from: Tr("分享")
                )
            }
            guard ok else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.16)) {
                    favorited = true
                }
                SystemHaptics.success()
            }
        }
    }

    private func presentSystemShare() {
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }),
              let root = scene.windows.first(where: \.isKeyWindow)?.rootViewController else {
            return
        }
        var presenter = root
        while let next = presenter.presentedViewController {
            presenter = next
        }
        let controller = UIActivityViewController(activityItems: items,
                                                  applicationActivities: nil)
        if let popover = controller.popoverPresentationController {
            popover.sourceView = presenter.view
            popover.sourceRect = CGRect(x: presenter.view.bounds.midX,
                                        y: presenter.view.bounds.maxY - 80,
                                        width: 1, height: 1)
        }
        presenter.present(controller, animated: true)
    }

    @MainActor
    private func loadLinkMetadata() async {
        fetchedLinkTitle = nil
        guard let url = shareURL,
              ["http", "https"].contains(url.scheme?.lowercased() ?? "") else {
            return
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 4
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue("text/html,application/xhtml+xml", forHTTPHeaderField: "Accept")

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              (200..<400).contains(http.statusCode),
              let html = String(
                data: data.prefix(768_000),
                encoding: .utf8
              ),
              !Task.isCancelled,
              let title = linkTitle(from: html) else {
            return
        }
        withAnimation(.easeOut(duration: 0.16)) {
            fetchedLinkTitle = title
        }
    }

    private func linkTitle(from html: String) -> String? {
        let patterns = [
            #"<meta[^>]+(?:property|name)\s*=\s*[\"']og:title[\"'][^>]+content\s*=\s*[\"']([^\"']+)[\"']"#,
            #"<meta[^>]+content\s*=\s*[\"']([^\"']+)[\"'][^>]+(?:property|name)\s*=\s*[\"']og:title[\"']"#,
            #"<title[^>]*>(.*?)</title>"#,
        ]
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(
                pattern: pattern,
                options: [.caseInsensitive, .dotMatchesLineSeparators]
            ) else { continue }
            let source = html as NSString
            guard let match = regex.firstMatch(
                in: html,
                range: NSRange(location: 0, length: source.length)
            ),
                  match.numberOfRanges > 1 else { continue }
            let raw = source.substring(with: match.range(at: 1))
                .replacingOccurrences(of: "<[^>]+>", with: " ",
                                      options: .regularExpression)
                .replacingOccurrences(of: "&amp;", with: "&")
                .replacingOccurrences(of: "&quot;", with: "\"")
                .replacingOccurrences(of: "&#39;", with: "'")
                .replacingOccurrences(of: "&lt;", with: "<")
                .replacingOccurrences(of: "&gt;", with: ">")
                .replacingOccurrences(of: "&nbsp;", with: " ")
                .replacingOccurrences(of: #"\s+"#, with: " ",
                                      options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !raw.isEmpty,
                  !raw.lowercased().hasPrefix("http"),
                  raw.count <= 160 else { continue }
            return raw
        }
        return nil
    }
}

func writeTempFile(name: String, text: String) -> URL? {
    let dir = FileManager.default.temporaryDirectory
    let url = dir.appendingPathComponent(name)
    do {
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    } catch {
        return nil
    }
}

/// Native system activity sheet used only for the explicit "More" action.
struct SystemShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(
            activityItems: items,
            applicationActivities: nil
        )
    }

    func updateUIViewController(
        _ uiViewController: UIActivityViewController,
        context: Context
    ) {}
}

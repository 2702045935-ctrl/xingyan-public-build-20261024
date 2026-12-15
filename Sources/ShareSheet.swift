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
/// The hierarchy follows WeChat: compact preview, a single action grid,
/// then one separated cancel action.
enum ShareSheetTheme {
    static let wechatGreen = Color.dyn(0x07C160, 0x2ABE72)
    static var accent: Color { wechatGreen }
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

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(12)
            .background(
                C.cardBg,
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(C.hairline, lineWidth: 0.6)
            }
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
            header
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    preview
                    actionGrid
                }
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 14)
            }
            cancelButton
        }
        .background(ShareSheetTheme.pageBackdrop(scheme).ignoresSafeArea())
        .presentationDragIndicator(.hidden)
        .presentationDetents([.height(430)])
        .sheet(isPresented: $showForward) {
            ForwardPickerView(items: forwardPayload) {
                dismiss()
            }
        }
        .task(id: shareURL?.absoluteString) {
            await loadLinkMetadata()
        }
    }

    private var header: some View {
        ZStack {
            Text(Tr("分享到"))
                .font(pf(17, .semibold))
                .foregroundStyle(ShareSheetTheme.ink(scheme))
                .frame(maxWidth: .infinity)

            HStack {
                Spacer(minLength: 0)
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Tr("关闭"))
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 10)
        .padding(.bottom, 12)
    }

    private var preview: some View {
        SharePreviewCard {
            HStack(spacing: 13) {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 54, height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else if let remoteImageURL {
                    AsyncImage(url: remoteImageURL) { phase in
                        if let value = phase.image {
                            value.resizable().scaledToFill()
                        } else {
                            previewPlaceholder
                        }
                    }
                    .frame(width: 54, height: 54)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                } else {
                    previewPlaceholder
                        .frame(width: 54, height: 54)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(primaryText)
                        .font(pf(15, .semibold))
                        .foregroundStyle(ShareSheetTheme.ink(scheme))
                        .lineLimit(2)
                    Text(previewTitle
                         + (shareURL.flatMap(readableHost).map { " · " + $0 } ?? ""))
                        .font(pf(11.5))
                        .foregroundStyle(ShareSheetTheme.secondaryInk(scheme))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var previewPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(C.controlSurface)
            Image(systemName: previewSymbol)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(C.subLabel)
        }
    }

    private var actionGrid: some View {
        LazyVGrid(
            columns: Array(
                repeating: GridItem(.flexible(), spacing: 8),
                count: 4
            ),
            spacing: 14
        ) {
            ShareActionTile(
                title: "发送给朋友",
                symbol: "message.fill",
                tint: ShareSheetTheme.wechatGreen,
                busy: preparingForward
            ) {
                prepareForward()
            }

            ShareActionTile(
                title: favorited ? "已收藏" : "收藏",
                symbol: favorited ? "star.fill" : "star",
                tint: Color(hex: 0xF2B43A)
            ) {
                favoriteContent()
            }

            if copyText != nil {
                ShareActionTile(
                    title: copied ? "已复制" : "复制内容",
                    symbol: copied ? "checkmark" : "doc.on.doc",
                    tint: Color(hex: 0x2F80ED)
                ) {
                    UIPasteboard.general.string = copyText
                    withAnimation(.easeOut(duration: 0.16)) { copied = true }
                    SystemHaptics.success()
                }
            }

            if image != nil {
                ShareActionTile(
                    title: saved ? "已保存" : "保存图片",
                    symbol: saved ? "checkmark" : "arrow.down.to.line.compact",
                    tint: Color(hex: 0x34C759)
                ) {
                    guard let image else { return }
                    UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
                    withAnimation(.easeOut(duration: 0.16)) { saved = true }
                    SystemHaptics.success()
                }
            }

            ShareActionTile(
                title: "更多",
                symbol: "ellipsis",
                tint: Color(hex: 0x8E8E93)
            ) {
                presentSystemShare()
            }
        }
    }

    private var cancelButton: some View {
        Button { dismiss() } label: {
            Text(Tr("取消"))
                .font(pf(16, .medium))
                .foregroundStyle(C.label)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(C.cardBg)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(C.hairline, lineWidth: 0.6)
                }
        }
        .buttonStyle(MenuPressStyle())
        .padding(.horizontal, 12)
        .padding(.top, 6)
        .padding(.bottom, max(10, L.safeBottom))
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

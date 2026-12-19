import SwiftUI
import UIKit

enum ChatBackgroundEffect: String, CaseIterable, Identifiable {
    case auto
    case original
    case blackBlur
    case whiteBlur

    /// Black and white blur are derived from the app appearance. Legacy
    /// stored values remain readable, but only Auto and Original are choices.
    static let selectableCases: [ChatBackgroundEffect] = [.auto, .original]

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto: return "自动"
        case .original: return "原景"
        case .blackBlur: return "黑模糊"
        case .whiteBlur: return "白模糊"
        }
    }

    var symbol: String {
        switch self {
        case .auto: return "circle.lefthalf.filled"
        case .original: return "photo"
        case .blackBlur: return "moon.fill"
        case .whiteBlur: return "sun.max.fill"
        }
    }

    func resolved(for scheme: ColorScheme) -> ChatBackgroundEffect {
        switch self {
        case .auto, .blackBlur, .whiteBlur:
            return scheme == .dark ? .blackBlur : .whiteBlur
        case .original:
            return .original
        }
    }
}

/// Media responses are rewritten to short-lived signed URLs. A wallpaper
/// setting is durable data, so never keep the signature, media host or query
/// in preferences or in the in-memory profile cache. Uploads are flat files;
/// reducing every known media-origin form back to `/uploads/<name>` lets
/// remote images refresh their signature or use the authenticated App route.
func canonicalChatBackgroundReference(_ raw: String) -> String {
    let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !value.isEmpty,
          value != "auto",
          !value.hasPrefix("data:"),
          !value.hasPrefix("solid:"),
          !value.hasPrefix("local-"),
          !value.hasPrefix("file://") else {
        return value
    }

    let lower = value.lowercased()
    let isRemote = lower.hasPrefix("http://") || lower.hasPrefix("https://")
    if isRemote, let components = URLComponents(string: value) {
        if let range = components.path.range(of: "/uploads/") {
            let candidate = String(components.path[range.lowerBound...])
            let name = (candidate as NSString).lastPathComponent
            if candidate == "/uploads/" + name,
               !name.isEmpty,
               name != ".",
               name != ".." {
                return "/uploads/" + name
            }
        }
        return value
    }

    let withoutQuery = String(
        value.prefix { $0 != "?" && $0 != "#" }
    )
    if withoutQuery.hasPrefix("/uploads/") {
        let name = (withoutQuery as NSString).lastPathComponent
        guard !name.isEmpty, name != ".", name != ".." else { return value }
        return "/uploads/" + name
    }
    if withoutQuery.hasPrefix("uploads/") {
        let name = (withoutQuery as NSString).lastPathComponent
        guard !name.isEmpty, name != ".", name != ".." else { return value }
        return "/uploads/" + name
    }
    return value
}

func normalizedChatBackground(_ path: String) -> String {
    let clean = path.trimmingCharacters(in: .whitespacesAndNewlines)
    switch clean {
    case "/bg/bw1.jpg", "solid:white": return "solid:white"
    case "/bg/bw2.jpg", "solid:black": return "solid:black"
    default: return canonicalChatBackgroundReference(clean)
    }
}

func defaultChatCanvasColor() -> Color {
    Color.dyn(0xFFFFFF, 0x000000)
}

func worldAndMeCanvasColor() -> Color {
    Color.dyn(0xFFFFFF, 0x000000)
}

func effectiveDefaultChatBackground(_ path: String) -> String {
    let normalized = normalizedChatBackground(path)
    return normalized == "solid:white" ? "" : normalized
}

func serverChatBackgroundRef(_ path: String) -> String {
    let clean = normalizedChatBackground(path)
    switch clean {
    case "solid:white": return "/bg/bw1.jpg"
    case "solid:black": return "/bg/bw2.jpg"
    default: return clean
    }
}

func chatBackgroundSolidColor(_ path: String) -> Color? {
    switch normalizedChatBackground(path) {
    case "solid:white": return .white
    case "solid:black": return Color(hex: 0x191919)
    default: return nil
    }
}

func renderedChatBackgroundSolidColor(_ path: String, dark: Bool) -> Color? {
    switch normalizedChatBackground(path) {
    case "solid:white", "solid:black":
        return dark ? Color(hex: 0x191919) : Color(hex: 0xFFFFFF)
    default:
        return nil
    }
}

func effectiveGlobalChatBackground(_ serverValue: String?) -> String {
    let local = ChatBgStore.shared.global()
    if !local.isEmpty { return normalizedChatBackground(local) }
    let server = serverValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    return server.isEmpty ? "auto" : normalizedChatBackground(server)
}

final class ChatBgStore: ObservableObject {
    static let shared = ChatBgStore()

    @Published private(set) var version = 0

    private let globalKey = "chris.chatBg.global"
    private let globalEffectKey = "chris.chatBgFx.global"

    private func key(_ chatId: String) -> String { "chris.chatBg." + chatId }
    private func effectKey(_ chatId: String) -> String {
        chatId.isEmpty ? globalEffectKey : "chris.chatBgFx." + chatId
    }

    func get(_ chatId: String) -> String {
        guard !chatId.isEmpty else { return "" }
        return normalizedChatBackground(
            UserDefaults.standard.string(forKey: key(chatId)) ?? ""
        )
    }

    func set(_ chatId: String, _ value: String) {
        guard !chatId.isEmpty else { return }
        let clean = normalizedChatBackground(value)
        if clean.isEmpty || clean == "auto" {
            UserDefaults.standard.removeObject(forKey: key(chatId))
        } else {
            UserDefaults.standard.set(clean, forKey: key(chatId))
        }
        version += 1
    }

    func global() -> String {
        normalizedChatBackground(
            UserDefaults.standard.string(forKey: globalKey) ?? ""
        )
    }

    func setGlobal(_ value: String) {
        let clean = normalizedChatBackground(value)
        if clean.isEmpty || clean == "auto" {
            UserDefaults.standard.removeObject(forKey: globalKey)
        } else {
            UserDefaults.standard.set(clean, forKey: globalKey)
        }
        version += 1
    }

    func effect(chatId: String = "") -> ChatBackgroundEffect {
        let local = UserDefaults.standard.string(forKey: effectKey(chatId)) ?? ""
        if let value = ChatBackgroundEffect(rawValue: local) {
            return normalizedEffect(value)
        }
        if !chatId.isEmpty {
            let global = UserDefaults.standard.string(forKey: globalEffectKey) ?? ""
            if let value = ChatBackgroundEffect(rawValue: global) {
                return normalizedEffect(value)
            }
        }
        return .auto
    }

    func setEffect(_ effect: ChatBackgroundEffect, chatId: String = "") {
        let clean = normalizedEffect(effect)
        if clean == .auto {
            UserDefaults.standard.removeObject(forKey: effectKey(chatId))
        } else {
            UserDefaults.standard.set(clean.rawValue, forKey: effectKey(chatId))
        }
        version += 1
    }

    private func normalizedEffect(
        _ effect: ChatBackgroundEffect
    ) -> ChatBackgroundEffect {
        switch effect {
        case .blackBlur, .whiteBlur:
            return .auto
        case .auto, .original:
            return effect
        }
    }

    func resetEffects() {
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys
        where key.hasPrefix("chris.chatBgFx.") {
            defaults.removeObject(forKey: key)
        }
        version += 1
    }

    func clearAll() {
        let prefix = "chris.chatBg."
        for key in UserDefaults.standard.dictionaryRepresentation().keys where key.hasPrefix(prefix) {
            UserDefaults.standard.removeObject(forKey: key)
        }
        for key in UserDefaults.standard.dictionaryRepresentation().keys
            where key.hasPrefix("chris.chatBgFx.") {
            UserDefaults.standard.removeObject(forKey: key)
        }
        UserDefaults.standard.removeObject(forKey: globalKey)
        UserDefaults.standard.removeObject(forKey: globalEffectKey)
        version += 1
    }
}

struct ChatBackgroundSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var chatId: String = ""
    var modal: Bool = false

    @State private var picking = false
    @State private var busy = false
    @State private var previewToneRevision = 0
    @State private var composingImage: UIImage?
    @State private var composingSource: UIImage?
    @State private var showingComposer = false

    static let presets: [String] = ["solid:white", "solid:black"]

    static let names: [String] = ["白色", "黑色"]

    private var shownPresets: [(path: String, name: String)] {
        Self.presets.enumerated().map { idx, path in
            (path, Self.names[min(idx, Self.names.count - 1)])
        }
    }

    private var inChat: Bool { !chatId.isEmpty }
    @ObservedObject private var store = ChatBgStore.shared

    private var defaultWallpaperPath: String {
        effectiveDefaultChatBackground(app.defaultChatBackground)
    }

    private var usingDefaultWallpaper: Bool {
        guard !defaultWallpaperPath.isEmpty else { return current == "auto" }
        return normalizedChatBackground(current)
            == normalizedChatBackground(defaultWallpaperPath)
    }

    private var current: String {
        if inChat {
            let local = store.get(chatId)
            if !local.isEmpty, local != "auto" { return local }
            let synced = app.me?.chatBackgrounds?[chatId] ?? ""
            let clean = normalizedChatBackground(synced)
            return clean.isEmpty ? "auto" : clean
        }
        let value = effectiveGlobalChatBackground(app.me?.chatBackground)
        return value.isEmpty ? "auto" : value
    }

    private var selectedEffect: ChatBackgroundEffect {
        store.effect(chatId: chatId)
    }

    var body: some View {
        standardBody
    }

    private var standardBody: some View {
        Form {
            Section {
                backgroundPreview
                    .frame(maxWidth: .infinity)
                    .listRowInsets(EdgeInsets(top: 14, leading: 14,
                                             bottom: 14, trailing: 14))
                    .listRowBackground(Color.clear)
            } header: {
                Text(Tr("预览"))
            }

            Section {
                wallpaperChoiceRow(
                    symbol: "photo.badge.plus",
                    tint: .accentColor,
                    title: Tr("从相册选择"),
                    subtitle: Tr("选择一张照片作为聊天壁纸"),
                    selected: false,
                    showsChevron: true
                ) {
                    picking = true
                }

                wallpaperChoiceRow(
                    symbol: "photo.on.rectangle.angled",
                    tint: .accentColor,
                    title: Tr("默认壁纸"),
                    subtitle: Tr("星言全景壁纸"),
                    selected: usingDefaultWallpaper
                ) {
                    pick(defaultWallpaperPath.isEmpty
                         ? "auto"
                         : defaultWallpaperPath)
                }

                if inChat {
                    wallpaperChoiceRow(
                        symbol: "arrow.triangle.2.circlepath",
                        tint: .secondary,
                        title: Tr("使用全局背景"),
                        subtitle: Tr("跟随全局设置变化"),
                        selected: current == "auto"
                    ) {
                        pick("auto")
                    }
                }
            } header: {
                Text(Tr("壁纸"))
            }

            Section {
                HStack(spacing: 18) {
                    ForEach(shownPresets, id: \.path) { item in
                        wallpaperSwatch(item)
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(Tr("纯色"))
            } footer: {
                Text(Tr("纯白和深空黑都会跟随应用深浅自动切换。"))
            }

            Section {
                Picker(
                    Tr("壁纸效果"),
                    selection: Binding(
                        get: { selectedEffect },
                        set: { effect in
                            UISelectionFeedbackGenerator().selectionChanged()
                            store.setEffect(effect, chatId: chatId)
                        }
                    )
                ) {
                    ForEach(ChatBackgroundEffect.selectableCases) { effect in
                        Label(Tr(effect.title), systemImage: effect.symbol)
                            .tag(effect)
                    }
                }
                .pickerStyle(.menu)
                .disabled(busy)
            } header: {
                Text(Tr("显示效果"))
            } footer: {
                Text(Tr("自动会严格跟随应用深浅，并选择黑模糊或白模糊。"))
            }

            if busy {
                Section {
                    HStack(spacing: 9) {
                        ProgressView()
                        Text(Tr("正在更新壁纸…"))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr(inChat || modal ? "更换壁纸" : "聊天背景"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if modal {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .accessibilityLabel(Tr("关闭"))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Tr("完成")) { dismiss() }
                }
            }
        }
        .sheet(isPresented: $picking) {
            PhotoPicker(
                maxSide: chatWallpaperDecodeSide(),
                onPreviewPick: beginComposingPreview,
                onPick: beginComposing
            )
        }
        .fullScreenCover(isPresented: $showingComposer) {
            if let image = composingImage {
                WallpaperCropView(
                    image: image,
                    originalImage: composingSource,
                    onCancel: {
                        showingComposer = false
                        composingImage = nil
                        composingSource = nil
                    },
                    onApply: { rendered in
                        showingComposer = false
                        composingImage = nil
                        composingSource = nil
                        upload(rendered)
                    }
                )
            }
        }
        .tint(.accentColor)
    }

    private var premiumBody: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 18) {
                premiumHeroPreview
                premiumQuickActions

                if busy {
                    HStack(spacing: 9) {
                        ProgressView()
                            .controlSize(.small)
                        Text(Tr("正在更新壁纸…"))
                            .font(pfStyled(size: 12.5, weight: .medium))
                            .foregroundStyle(.secondary)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(C.cardBg)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                    )
                }

                premiumSectionTitle(Tr("壁纸来源"))
                premiumSourceCard

                premiumSectionTitle(Tr("纯色"))
                HStack(spacing: 12) {
                    ForEach(shownPresets, id: \.path) { item in
                        wallpaperSwatch(item)
                    }
                }

                premiumSectionTitle(Tr("显示效果"))
                premiumEffectGrid
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, max(28, L.safeBottom + 20))
        }
        .background(premiumPageBackground.ignoresSafeArea())
        .navigationTitle(Tr("更换壁纸"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if modal {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .accessibilityLabel(Tr("关闭"))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(Tr("完成")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .sheet(isPresented: $picking) {
            PhotoPicker(
                maxSide: chatWallpaperDecodeSide(),
                onPreviewPick: beginComposingPreview,
                onPick: beginComposing
            )
        }
        .fullScreenCover(isPresented: $showingComposer) {
            if let image = composingImage {
                WallpaperCropView(
                    image: image,
                    originalImage: composingSource,
                    onCancel: {
                        showingComposer = false
                        composingImage = nil
                        composingSource = nil
                    },
                    onApply: { rendered in
                        showingComposer = false
                        composingImage = nil
                        composingSource = nil
                        upload(rendered)
                    }
                )
            }
        }
        .tint(.accentColor)
    }

    private var premiumPageBackground: some View {
        ZStack {
            C.pageBg
            LinearGradient(
                colors: [
                    C.green.opacity(scheme == .dark ? 0.075 : 0.045),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .center
            )
        }
    }

    private var premiumHeroPreview: some View {
        let effect = selectedEffect.resolved(for: scheme)
        return ZStack {
            wallpaperArtwork(path: immersivePath, effect: effect)

            LinearGradient(
                colors: [
                    Color.black.opacity(0.10),
                    Color.clear,
                    Color.black.opacity(0.46)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    premiumGlassBadge(
                        symbol: "eye.fill",
                        title: Tr("实时预览")
                    )
                    Spacer(minLength: 8)
                    premiumGlassBadge(
                        symbol: selectedEffect.symbol,
                        title: Tr(selectedEffect.title)
                    )
                }

                Spacer(minLength: 10)

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(Tr("今天也换上了喜欢的背景。"))
                            .font(pfStyled(size: 13.5, weight: .medium))
                            .foregroundStyle(Color(hex: 0x17211D))
                        Text("09:41")
                            .font(pfStyled(size: 9.5, weight: .medium))
                            .foregroundStyle(Color(hex: 0x68716D))
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background(
                        Color.white.opacity(0.95),
                        in: RoundedRectangle(
                            cornerRadius: 12,
                            style: .continuous
                        )
                    )
                    Spacer(minLength: 58)
                }

                HStack(alignment: .bottom) {
                    Spacer(minLength: 68)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(Tr("聊天层次更舒服了。"))
                            .font(pfStyled(size: 13.5, weight: .medium))
                            .foregroundStyle(.white)
                        Text("09:42")
                            .font(pfStyled(size: 9.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 8)
                    .background(
                        Color(hex: 0x0C7A70),
                        in: RoundedRectangle(
                            cornerRadius: 12,
                            style: .continuous
                        )
                    )
                }

                HStack {
                    premiumGlassBadge(
                        symbol: "photo.on.rectangle.angled",
                        title: currentWallpaperLabel
                    )
                    Spacer(minLength: 0)
                }
            }
            .padding(15)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 286)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(
                    scheme == .dark
                        ? Color.white.opacity(0.11)
                        : Color.black.opacity(0.08),
                    lineWidth: 0.7
                )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.30 : 0.12),
            radius: 20,
            y: 10
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Tr("壁纸实时预览"))
    }

    private func premiumGlassBadge(symbol: String,
                                   title: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 11.5, weight: .semibold))
            Text(title)
                .font(pfStyled(size: 11.5, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule()),
                interactive: false,
                showsEdge: true
            )
        }
    }

    private var currentWallpaperLabel: String {
        let value = normalizedChatBackground(current)
        if current == "auto" {
            return inChat ? Tr("跟随全局背景") : Tr("自动背景")
        }
        switch value {
        case "solid:white": return Tr("纯白")
        case "solid:black": return Tr("深空黑")
        default:
            if value.hasPrefix("local-") || value.hasPrefix("/uploads/") {
                return Tr("我的壁纸")
            }
            return Tr("默认壁纸")
        }
    }

    @ViewBuilder
    private func wallpaperArtwork(path: String,
                                  effect: ChatBackgroundEffect,
                                  dark: Bool? = nil) -> some View {
        if let solid = renderedChatBackgroundSolidColor(
            path,
            dark: dark ?? (scheme == .dark)
        ) {
            solid
        } else if !path.isEmpty {
            if effect == .original {
                RemoteImage(
                    path: path,
                    mode: .fill,
                    maxSide: chatWallpaperDecodeSide(),
                    usesWallpaperCache: true
                )
            } else {
                ChatWallpaperEffectImage(path: path, effect: effect)
            }
        } else {
            ChatDefaultWallpaper()
        }
    }

    private var premiumQuickActions: some View {
        HStack(spacing: 12) {
            premiumActionTile(
                symbol: "photo.on.rectangle.angled",
                title: Tr("从相册选择"),
                detail: Tr("原图无损 · 本机优先"),
                emphasized: true
            ) {
                picking = true
            }
            premiumActionTile(
                symbol: "arrow.counterclockwise",
                title: Tr("恢复默认"),
                detail: Tr("星言全景壁纸"),
                emphasized: false
            ) {
                pick(defaultWallpaperPath.isEmpty
                     ? "auto"
                     : defaultWallpaperPath)
            }
        }
        .disabled(busy)
    }

    private func premiumActionTile(symbol: String,
                                   title: String,
                                   detail: String,
                                   emphasized: Bool,
                                   action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 11) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(emphasized ? Color.white : C.label)
                    .frame(width: 40, height: 40)
                    .background {
                        RoundedRectangle(
                            cornerRadius: 13,
                            style: .continuous
                        )
                        .fill(
                            emphasized
                                ? C.green
                                : Color.primary.opacity(0.065)
                        )
                    }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(pfStyled(size: 15, weight: .semibold))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text(detail)
                        .font(pfStyled(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(13)
            .background(C.cardBg)
            .clipShape(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        emphasized
                            ? C.green.opacity(0.18)
                            : Color.primary.opacity(0.075),
                        lineWidth: 0.7
                    )
            }
            .contentShape(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
        }
        .buttonStyle(XDesignPressStyle(scale: 0.975))
    }

    private func premiumSectionTitle(_ title: String) -> some View {
        Text(title)
            .font(pfStyled(size: 12.5, weight: .semibold))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
            .padding(.top, 2)
    }

    private var premiumSourceCard: some View {
        VStack(spacing: 0) {
            premiumSourceRow(
                symbol: "photo.on.rectangle.angled",
                title: Tr("默认壁纸"),
                subtitle: Tr("星言全景壁纸，上下连续"),
                selected: usingDefaultWallpaper
            ) {
                pick(defaultWallpaperPath.isEmpty
                     ? "auto"
                     : defaultWallpaperPath)
            }

            if inChat {
                Rectangle()
                    .fill(Color.primary.opacity(0.065))
                    .frame(height: 0.6)
                    .padding(.leading, 58)
                premiumSourceRow(
                    symbol: "arrow.triangle.2.circlepath",
                    title: Tr("使用全局背景"),
                    subtitle: Tr("跟随聊天背景设置自动变化"),
                    selected: current == "auto"
                ) {
                    pick("auto")
                }
            }
        }
        .background(C.cardBg)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.primary.opacity(0.075), lineWidth: 0.7)
        }
        .disabled(busy)
    }

    private func premiumSourceRow(symbol: String,
                                  title: String,
                                  subtitle: String,
                                  selected: Bool,
                                  action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 15.5, weight: .semibold))
                    .foregroundStyle(C.green)
                    .frame(width: 34, height: 34)
                    .background(
                        C.green.opacity(scheme == .dark ? 0.18 : 0.10),
                        in: RoundedRectangle(
                            cornerRadius: 10,
                            style: .continuous
                        )
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(pfStyled(size: 15.5, weight: .medium))
                        .foregroundStyle(C.label)
                    Text(subtitle)
                        .font(pfStyled(size: 11.5, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(C.green)
                        .symbolRenderingMode(.hierarchical)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.99))
    }

    private var premiumEffectGrid: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 8),
            count: 4
        )
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(ChatBackgroundEffect.selectableCases) { effect in
                let selected = selectedEffect == effect
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    store.setEffect(effect, chatId: chatId)
                } label: {
                    VStack(spacing: 7) {
                        Image(systemName: effect.symbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(selected ? C.green : C.subLabel)
                        Text(Tr(effect.title))
                            .font(pfStyled(size: 11.5, weight: .medium))
                            .foregroundStyle(selected ? C.label : C.subLabel)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 74)
                    .background {
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                        .fill(
                            selected
                                ? C.green.opacity(scheme == .dark ? 0.22 : 0.11)
                                : Color.primary.opacity(0.045)
                        )
                    }
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                        .stroke(
                            selected
                                ? C.green.opacity(0.62)
                                : Color.primary.opacity(0.07),
                            lineWidth: selected ? 1.2 : 0.6
                        )
                    }
                    .contentShape(
                        RoundedRectangle(
                            cornerRadius: 16,
                            style: .continuous
                        )
                    )
                }
                .buttonStyle(XDesignPressStyle(scale: 0.96))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private func wallpaperChoiceRow(symbol: String,
                                    tint: Color,
                                    title: String,
                                    subtitle: String,
                                    selected: Bool,
                                    showsChevron: Bool = false,
                                    action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(tint)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(pfStyled(size: 15.5, weight: .medium))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(pfStyled(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                } else if showsChevron {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.vertical, 4)
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(busy)
    }

    private func wallpaperSwatch(_ item: (path: String, name: String)) -> some View {
        let selected = normalizedChatBackground(current) == item.path
        return Button {
            pick(item.path)
        } label: {
            VStack(spacing: 7) {
                ZStack {
                    if let solid = chatBackgroundSolidColor(item.path) {
                        solid
                    } else {
                        C.pageBg
                    }
                    if selected {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 24, height: 24)
                            .overlay {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(Color.accentColor)
                            }
                    }
                }
                .frame(width: 68, height: 68)
                .clipShape(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(
                            selected
                                ? Color.accentColor
                                : Color.primary.opacity(0.12),
                            lineWidth: selected ? 2 : 0.7
                        )
                }

                Text(Tr(item.name))
                    .font(.footnote.weight(selected ? .semibold : .regular))
                    .foregroundStyle(.primary)
            }
            .frame(width: 82)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(busy)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var immersivePath: String {
        let currentPath = current == "auto"
            ? (inChat ? effectiveGlobalChatBackground(app.me?.chatBackground) : "auto")
            : current
        return currentPath == "auto"
            ? effectiveDefaultChatBackground(app.defaultChatBackground)
            : normalizedChatBackground(currentPath)
    }

    private var immersiveBody: some View {
        ZStack(alignment: .bottom) {
            immersiveBackdrop
                .ignoresSafeArea()

            LinearGradient(
                colors: [
                    Color.black.opacity(0.03),
                    Color.clear,
                    Color.black.opacity(0.58)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            immersiveControls
                .padding(.horizontal, 14)
                .padding(.bottom, max(12, L.safeBottom + 4))

            VStack {
                HStack(spacing: 10) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background {
                                GlassBackground(
                                    shape: Circle(),
                                    opacity: 0.92,
                                    edgeAlpha: 0.42,
                                    native: true,
                                    tint: Color.black.opacity(0.16)
                                )
                            }
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(Tr("聊天背景"))
                            .font(pfStyled(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(Tr("实时预览 · 沉浸式延展"))
                            .font(pfStyled(size: 10.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.68))
                    }
                    Spacer(minLength: 0)

                    if busy {
                        ProgressView()
                            .tint(.white)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.top, L.safeTop + 8)
                Spacer(minLength: 0)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(scheme)
        .sheet(isPresented: $picking) {
            PhotoPicker(
                maxSide: chatWallpaperDecodeSide(),
                onPreviewPick: beginComposingPreview,
                onPick: beginComposing
            )
        }
        .fullScreenCover(isPresented: $showingComposer) {
            if let image = composingImage {
                WallpaperCropView(
                    image: image,
                    originalImage: composingSource,
                    onCancel: {
                        showingComposer = false
                        composingImage = nil
                        composingSource = nil
                    },
                    onApply: { rendered in
                        showingComposer = false
                        composingImage = nil
                        composingSource = nil
                        upload(rendered)
                    }
                )
            }
        }
    }

    private var immersiveBackdrop: some View {
        let effect = selectedEffect.resolved(for: scheme)
        return ZStack {
            (effect == .blackBlur
             ? Color.black
             : Color(hex: 0xF2F2F7))

            if let solid = renderedChatBackgroundSolidColor(
                immersivePath,
                dark: scheme == .dark
            ) {
                solid
            } else if !immersivePath.isEmpty {
                if effect == .original {
                    RemoteImage(path: immersivePath,
                                mode: .fill,
                                maxSide: chatWallpaperDecodeSide(),
                                usesWallpaperCache: true)
                        .id("immersive-" + immersivePath)
                } else {
                    ChatWallpaperEffectImage(path: immersivePath, effect: effect)
                        .id("immersive-" + immersivePath + "#" + effect.rawValue)
                }
            } else {
                ChatDefaultWallpaper()
            }

            if effect == .blackBlur {
                Color.black.opacity(0.075)
            } else if effect == .whiteBlur {
                Color.white.opacity(0.018)
            }
        }
        .animation(.easeOut(duration: 0.22), value: effect)
    }

    private var immersiveControls: some View {
        VStack(spacing: 14) {
            HStack {
                Text(Tr("背景显示"))
                    .font(pfStyled(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Text(Tr("跟随系统"))
                    .font(pfStyled(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                Image(systemName: scheme == .dark
                      ? "moon.fill" : "sun.max.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(OrbitTheme.jade)
                Text(Tr(scheme == .dark
                        ? "深色模式自动使用黑模糊"
                        : "浅色模式保持全景上下连贯"))
                    .font(pfStyled(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 9) {
                immersiveAction("photo.on.rectangle", Tr("默认壁纸")) {
                    pick(defaultWallpaperPath.isEmpty ? "auto" : defaultWallpaperPath)
                }
                immersiveAction("photo.badge.plus", Tr("从相册")) {
                    picking = true
                }
                immersiveAction("arrow.triangle.2.circlepath", Tr("自动背景")) {
                    pick("auto")
                }
            }
            .disabled(busy)

            Text(Tr("浅色保持完整全景；深色使用同图黑模糊，遮罩只处理壁纸，不会透出聊天文字。"))
                .font(pfStyled(size: 10.5))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background {
            GlassBackground(
                shape: RoundedRectangle(cornerRadius: 24, style: .continuous),
                opacity: scheme == .dark ? 0.90 : 0.84,
                edgeAlpha: 0.44,
                shadow: true,
                seed: 0.63,
                native: true
            )
        }
    }

    private func immersiveAction(_ symbol: String,
                                 _ title: String,
                                 action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                Text(title)
                    .font(pfStyled(size: 11.5, weight: .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Color.primary.opacity(0.055))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(Color.primary.opacity(0.075), lineWidth: 0.6)
            }
        }
        .buttonStyle(.plain)
    }

    private var resolvedPreviewPath: String {
        let currentPath = current == "auto"
            ? (inChat ? effectiveGlobalChatBackground(app.me?.chatBackground) : "auto")
            : current
        return currentPath == "auto"
            ? effectiveDefaultChatBackground(app.defaultChatBackground)
            : normalizedChatBackground(currentPath)
    }

    private var previewAppearanceScheme: ColorScheme {
        _ = previewToneRevision
        let currentScheme = AppCanvas.isDark(
            appearance: app.appearance,
            scheme: scheme
        ) ? ColorScheme.dark : ColorScheme.light
        switch selectedEffect {
        case .auto, .blackBlur, .whiteBlur:
            return currentScheme
        case .original:
            break
        }
        let path = resolvedPreviewPath
        switch path {
        case "solid:black", "solid:white":
            return currentScheme
        default:
            break
        }
        guard !path.isEmpty,
              let luminance = ChatWallpaperMemoryCache.shared.luminance(
                for: path
              ) else {
            return currentScheme
        }
        return ChatWallpaperTone.prefersDark(for: luminance) ? .dark : .light
    }

    private var backgroundPreview: some View {
        let path = resolvedPreviewPath
        let appearance = previewAppearanceScheme
        let effect = selectedEffect.resolved(for: appearance)
        return ZStack {
            wallpaperArtwork(
                path: path,
                effect: effect,
                dark: appearance == .dark
            )

            LinearGradient(
                colors: [
                    Color.black.opacity(0.02),
                    Color.clear,
                    Color.black.opacity(0.18)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(spacing: 8) {
                Spacer(minLength: 0)

                HStack {
                    previewBubble(Tr("你好"), mine: false)
                    Spacer(minLength: 38)
                }

                HStack {
                    Spacer(minLength: 48)
                    previewBubble(Tr("好"), mine: true)
                }

                HStack(spacing: 8) {
                    Image(systemName: "plus")
                    Text(Tr("输入消息"))
                    Spacer(minLength: 0)
                    Image(systemName: "mic")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .frame(height: 36)
                .background(
                    .ultraThinMaterial,
                    in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 0.6)
                }
            }
            .padding(12)
        }
        .environment(\.colorScheme, appearance)
        .frame(width: 184, height: 304)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.primary.opacity(0.10), lineWidth: 0.7)
        }
        .shadow(
            color: Color.black.opacity(appearance == .dark ? 0.24 : 0.07),
            radius: 8,
            y: 3
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Tr("壁纸预览"))
    }

    private func previewBubble(_ text: String, mine: Bool) -> some View {
        let fill = mine
            ? Color.dyn(0x2B5D88, 0x2B618C)
            : Color.dyn(0xFFFFFF, 0x222222)
        let ink = mine
            ? Color(hex: 0xF7FAFC)
            : Color.dyn(0x17191C, 0xEDF1EE)
        return HStack(spacing: 5) {
            Text(text)
                .font(.system(size: 12.5))
            Text("09:41")
                .font(.system(size: 8.5, weight: .medium).monospacedDigit())
                .opacity(0.58)
                .padding(.top, 4)
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(
            fill,
            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
        }
    }

    private func pick(_ path: String, cacheKey: String = "") {

        primeBackgroundCache(path: path, cacheKey: cacheKey)
        let storedPath = serverChatBackgroundRef(path)
        if inChat {
            applyChatBackground(storedPath)
            Task {
                busy = true
                if let saved = await API.shared.changeChatBackground(chatId: chatId, path: storedPath) {
                    ChatBgStore.shared.set(chatId, storedPath)
                    applySyncedChatBackgrounds(saved)
                }
                busy = false
            }
            return
        }
        store.setGlobal(storedPath)
        if path == "auto" {
            store.resetEffects()
        }
        ChatThemeStore.shared.clearAll()
        if var me = app.me {
            me.chatBackground = storedPath
            app.me = me
            app.rememberLastUser()
        }
        Task {
            busy = true
            if path == "auto" {
                // 全局背景和所有会话覆盖必须由同一个请求一起清除，避免旧分片回写。
                let reset = await API.shared.resetChatBackgrounds()
                var saved = reset
                if !saved {
                    saved = await API.shared.changeBackground("auto")
                }
                if saved {
                    store.setGlobal("auto")
                    if var me = app.me {
                        me.chatBackground = "auto"
                        me.chatBackgrounds = [:]
                        app.me = me
                        app.rememberLastUser()
                    }
                } else {
                    store.setGlobal("auto")
                }
            } else {
                if let user = await API.shared.changeBackgroundSaved(storedPath) {
                    store.setGlobal(user.chatBackground ?? storedPath)
                    app.applyMyProfileUser(user)
                } else {
                    store.setGlobal(storedPath)
                }
            }
            busy = false
        }
    }

    private func upload(_ image: UIImage) {
        let localPath = "local-bg-" + UUID().uuidString
        primeBackgroundCache(path: localPath, image: image)
        if inChat {
            applyChatBackground(localPath)
        } else {
            ChatBgStore.shared.setGlobal(localPath)
            ChatThemeStore.shared.clearAll()
            if var me = app.me {
                me.chatBackground = localPath
                app.me = me
                app.rememberLastUser()
            }
        }

        busy = true
        Task {
            if let url = try? await API.shared.uploadWallpaper(image: image) {
                primeBackgroundCache(path: url, image: image)
                if inChat {
                    if let saved = await API.shared.changeChatBackground(chatId: chatId, path: url) {
                        applyChatBackground(url)
                        applySyncedChatBackgrounds(saved)
                    } else {
                        applyChatBackground(localPath)
                    }
                } else {
                    ChatBgStore.shared.setGlobal(url)
                    if var me = app.me {
                        me.chatBackground = url
                        app.me = me
                        app.rememberLastUser()
                    }
                    if let user = await API.shared.changeBackgroundSaved(url) {
                        ChatBgStore.shared.setGlobal(user.chatBackground ?? url)
                        app.applyMyProfileUser(user)
                    } else {
                        ChatBgStore.shared.setGlobal(url)
                    }
                }
            }
            busy = false
        }
    }

    private func beginComposing(_ image: UIImage) {
        picking = false
        if showingComposer {
            composingSource = image
            return
        }
        composingImage = image
        composingSource = image
        showingComposer = true
        busy = false
    }

    private func beginComposingPreview(_ image: UIImage) {
        picking = false
        composingImage = image
        composingSource = nil
        showingComposer = true
        busy = false
    }

    private func applyChatBackground(_ path: String) {
        ChatThemeStore.shared.clear(chatId: chatId)
        let clean = normalizedChatBackground(path)
        ChatBgStore.shared.set(chatId, clean)
        if clean.isEmpty || clean == "auto" {
            ChatBgStore.shared.setEffect(.auto, chatId: chatId)
        }
        guard var me = app.me else { return }
        var map = me.chatBackgrounds ?? [:]
        if clean.isEmpty || clean == "auto" {
            map.removeValue(forKey: chatId)
        } else {
            map[chatId] = clean
        }
        me.chatBackgrounds = map
        app.me = me
    }

    private func applySyncedChatBackgrounds(_ map: [String: String]) {
        guard var me = app.me else { return }
        var cleanMap: [String: String] = [:]
        for (chatId, value) in map {
            let clean = normalizedChatBackground(value)
            guard !clean.isEmpty, clean != "auto" else { continue }
            cleanMap[chatId] = clean
        }
        me.chatBackgrounds = cleanMap
        app.me = me
    }

    private func cacheWallpaperLuminance(_ image: UIImage, path: String) {
        guard let cgImage = image.cgImage else { return }
        Task { @MainActor in
            let luminance = await Task.detached(priority: .utility) {
                ChatWallpaperTone.samples(cgImage)?.full[0]
            }.value
            guard let luminance else { return }
            ChatWallpaperMemoryCache.shared.putLuminance(
                luminance,
                for: path
            )
            previewToneRevision &+= 1
        }
    }

    private func primeBackgroundCache(path: String, cacheKey: String = "", image: UIImage? = nil) {
        guard !path.isEmpty, path != "auto" else { return }
        guard chatBackgroundSolidColor(path) == nil else { return }
        if let image = image {
            ImageStore.shared.put(path, image)
            ChatWallpaperMemoryCache.shared.put(path, image)
            cacheWallpaperLuminance(image, path: path)
            Task.detached(priority: .utility) {
                // Wallpaper is already rendered at the user's crop and native
                // ceiling by WallpaperCropView. Keep that exact pixel result
                // locally as lossless PNG; never add a second JPEG generation.
                if let data = image.pngData() {
                    ImageStore.shared.diskWrite(path, data)
                    // Keep the original local bytes for both the optimistic
                    // local reference and the remote reference that replaces
                    // it after upload. Relaunches stay local-first and avoid
                    // downloading or recompressing the same wallpaper again.
                    if path.hasPrefix("local-bg-")
                        || path.hasPrefix("/uploads/") {
                        LocalStore.keep(path, data: data)
                    }
                }
            }
            return
        }
        guard !cacheKey.isEmpty, cacheKey != path else { return }
        if let cached = ImageStore.shared.get(cacheKey) {
            ImageStore.shared.put(path, cached)
            ChatWallpaperMemoryCache.shared.put(path, cached)
            cacheWallpaperLuminance(cached, path: path)
            return
        }
        Task.detached(priority: .utility) {
            if let data = ImageStore.shared.diskRead(cacheKey),
                let image = RemoteImage.downsampled(data, maxSide: chatWallpaperDecodeSide()) {
                ImageStore.shared.put(path, image)
                ChatWallpaperMemoryCache.shared.put(path, image)
                if let cgImage = image.cgImage,
                   let luminance = ChatWallpaperTone.samples(cgImage)?.full[0] {
                    ChatWallpaperMemoryCache.shared.putLuminance(
                        luminance,
                        for: path
                    )
                }
                ImageStore.shared.diskWrite(path, data)
            }
        }
    }
}

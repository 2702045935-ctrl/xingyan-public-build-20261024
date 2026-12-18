import SwiftUI
import UIKit

enum ChatAppearancePreset: String, CaseIterable, Identifiable {
    case whatsapp
    case liquidGlass
    case aurora
    case porcelain
    case olive
    case champagne
    case midnight
    case rose
    case ocean
    case sage
    case lavender
    case sunset
    case graphite
    case mint
    case sand

    var id: String { rawValue }

    /// 液态玻璃因渲染开销下线；保留枚举值仅用于兼容旧配置，
    /// 不会出现在主题列表或新选择中。
    static var allCases: [ChatAppearancePreset] {
        [
            .whatsapp,
            .aurora,
            .porcelain,
            .olive,
            .champagne,
            .midnight,
            .rose,
            .ocean,
            .sage,
            .lavender,
            .sunset,
            .graphite,
            .mint,
            .sand
        ]
    }

    var title: String {
        switch self {
        case .whatsapp: return Tr("黑白")
        case .liquidGlass: return Tr("液态玻璃")
        case .aurora: return Tr("极光")
        case .porcelain: return Tr("瓷釉")
        case .olive: return Tr("橄榄墨")
        case .champagne: return Tr("曜金")
        case .midnight: return Tr("午夜蓝")
        case .rose: return Tr("玫瑰")
        case .ocean: return Tr("海洋")
        case .sage: return Tr("鼠尾草")
        case .lavender: return Tr("薰衣草")
        case .sunset: return Tr("日落")
        case .graphite: return Tr("石墨")
        case .mint: return Tr("薄荷")
        case .sand: return Tr("沙丘")
        }
    }

    var subtitle: String {
        switch self {
        case .whatsapp: return Tr("光感黑白画布与墨蓝收发层级")
        case .liquidGlass: return Tr("无色全透明玻璃气泡，与输入框同源")
        case .aurora: return Tr("青绿流光与深空紫，浅深都有玻璃层次")
        case .porcelain: return Tr("冷白瓷面与石墨气泡，克制的系统级层次")
        case .olive: return Tr("低饱和橄榄与象牙纸感，深浅都安静")
        case .champagne: return Tr("黑曜石与香槟金，浅深都有高级光泽")
        case .midnight: return Tr("深色聊天与苹果蓝气泡")
        case .rose: return Tr("柔和暖色聊天氛围")
        case .ocean: return Tr("清爽蓝色收发层级")
        case .sage: return Tr("低饱和自然绿色")
        case .lavender: return Tr("柔和紫色聊天氛围")
        case .sunset: return Tr("暖橙与珊瑚色气泡")
        case .graphite: return Tr("专业克制的深灰层级")
        case .mint: return Tr("轻盈清凉的薄荷绿")
        case .sand: return Tr("温暖中性的大地色")
        }
    }

    var symbol: String {
        switch self {
        case .whatsapp: return "message.fill"
        case .liquidGlass: return "drop.fill"
        case .aurora: return "sparkles"
        case .porcelain: return "circle.hexagongrid.fill"
        case .olive: return "leaf.circle.fill"
        case .champagne: return "crown.fill"
        case .midnight: return "moon.stars.fill"
        case .rose: return "heart.fill"
        case .ocean: return "water.waves"
        case .sage: return "leaf.fill"
        case .lavender: return "sparkles"
        case .sunset: return "sun.horizon.fill"
        case .graphite: return "circle.grid.cross.fill"
        case .mint: return "drop.fill"
        case .sand: return "mountain.2.fill"
        }
    }

    var mine: Color {
        switch self {
        case .whatsapp: return Color.dyn(0x2B5D88, 0x2B618C)
        case .liquidGlass: return .clear
        case .aurora: return Color.dyn(0x0B7A78, 0x147C73)
        case .porcelain: return Color.dyn(0x2C3338, 0x4A555E)
        case .olive: return Color.dyn(0x5E6A3D, 0x4F5A32)
        case .champagne: return Color.dyn(0x1B1A18, 0x6B5325)
        case .midnight: return Color.dyn(0x0A84FF, 0x0A84FF)
        case .rose: return Color.dyn(0xD94A6A, 0xB83A58)
        case .ocean: return Color.dyn(0x007AFF, 0x1263C7)
        case .sage: return Color.dyn(0x5B8C6E, 0x367456)
        case .lavender: return Color.dyn(0x7867C9, 0x6553B8)
        case .sunset: return Color.dyn(0xE06B42, 0xB94A2C)
        case .graphite: return Color.dyn(0x50555C, 0x3A3F45)
        case .mint: return Color.dyn(0x258F7A, 0x1D7568)
        case .sand: return Color.dyn(0xA77B4F, 0x775639)
        }
    }

    var mineInk: Color {
        switch self {
        case .whatsapp: return Color.dyn(0xF7FAFC, 0xF7FAFC)
        case .liquidGlass: return Color(hex: 0x0A0B0C)
        default: return Color.dyn(0xF7F9F6, 0xEDF1EE)
        }
    }

    var mineSecondaryInk: Color {
        switch self {
        case .whatsapp: return Color.dyn(0xD7E8F5, 0xDCEBF7)
        case .liquidGlass: return Color(hex: 0x111315).opacity(0.68)
        default: return Color.dyn(0xD8F5EC, 0xE3EAE6)
        }
    }

    var other: Color {
        switch self {
        case .whatsapp: return Color.dyn(0xFFFFFF, 0x222222)
        case .liquidGlass: return .clear
        case .aurora: return Color.dyn(0xFFFFFF, 0x172426)
        case .porcelain: return Color.dyn(0xFFFFFF, 0x2A3035)
        case .olive: return Color.dyn(0xFFFEFA, 0x23261E)
        case .champagne: return Color.dyn(0xFFFFFF, 0x242119)
        case .midnight: return Color.dyn(0xFFFFFF, 0x1C1C1E)
        case .rose: return Color.dyn(0xFFF8FA, 0x241E22)
        case .ocean: return Color.dyn(0xF5FAFF, 0x182431)
        case .sage: return Color.dyn(0xF7FAF7, 0x1D2420)
        case .lavender: return Color.dyn(0xFAF8FF, 0x211D2B)
        case .sunset: return Color.dyn(0xFFFAF6, 0x281A15)
        case .graphite: return Color.dyn(0xFFFFFF, 0x1B1D20)
        case .mint: return Color.dyn(0xF5FFFC, 0x13231F)
        case .sand: return Color.dyn(0xFFFBF4, 0x241E18)
        }
    }

    var canvas: Color {
        switch self {
        case .whatsapp: return Color.dyn(0xFFFFFF, 0x000000)
        case .liquidGlass: return Color(hex: 0xF1F4F2)
        case .aurora: return Color.dyn(0xF1F8F7, 0x191919)
        case .porcelain: return Color.dyn(0xF1F3F4, 0x191919)
        case .olive: return Color.dyn(0xF4F3EC, 0x191919)
        case .champagne: return Color.dyn(0xF7F3E9, 0x191919)
        case .midnight: return Color.dyn(0xF2F2F7, 0x191919)
        case .rose: return Color.dyn(0xF8F0F3, 0x191919)
        case .ocean: return Color.dyn(0xEFF6FA, 0x191919)
        case .sage: return Color.dyn(0xEDF3ED, 0x191919)
        case .lavender: return Color.dyn(0xF3F0FA, 0x191919)
        case .sunset: return Color.dyn(0xFAF1EC, 0x191919)
        case .graphite: return Color.dyn(0xF2F2F2, 0x191919)
        case .mint: return Color.dyn(0xEBF7F3, 0x191919)
        case .sand: return Color.dyn(0xF5EFE5, 0x191919)
        }
    }

    var panel: Color {
        switch self {
        case .whatsapp: return Color.dyn(0xF0F2F5, 0x1C1C1E)
        case .liquidGlass: return Color(hex: 0xF5F7F6)
        case .aurora: return Color.dyn(0xE7F1F0, 0x111A1B)
        case .porcelain: return Color.dyn(0xE8ECEE, 0x17191B)
        case .olive: return Color.dyn(0xEAE9E0, 0x171A12)
        case .champagne: return Color.dyn(0xEFE9DC, 0x18140E)
        case .midnight: return Color.dyn(0xF2F2F7, 0x121212)
        case .rose: return Color.dyn(0xF7EDF1, 0x171113)
        case .ocean: return Color.dyn(0xEAF3F9, 0x0C1B27)
        case .sage: return Color.dyn(0xEAF1EA, 0x101813)
        case .lavender: return Color.dyn(0xF0ECF8, 0x1A1721)
        case .sunset: return Color.dyn(0xF8EAE3, 0x20120D)
        case .graphite: return Color.dyn(0xEEEEEF, 0x171717)
        case .mint: return Color.dyn(0xE6F4EF, 0x101B18)
        case .sand: return Color.dyn(0xF0E8DC, 0x1A1510)
        }
    }

    var previewBackground: Color {
        switch self {
        case .whatsapp: return Color.dyn(0xFFFFFF, 0x000000)
        case .liquidGlass: return Color(hex: 0xEEF3F1)
        case .aurora: return Color.dyn(0xEEF6F3, 0x171D1B)
        case .porcelain: return Color.dyn(0xF2F4F5, 0x17191B)
        case .olive: return Color.dyn(0xF1F0E7, 0x191B15)
        case .champagne: return Color.dyn(0xF3EBDD, 0x1B1711)
        case .midnight: return Color.dyn(0xEDF1F8, 0x080B12)
        case .rose: return Color.dyn(0xF7EAEF, 0x1C1518)
        case .ocean: return Color.dyn(0xE7F2F8, 0x101C25)
        case .sage: return Color.dyn(0xE8F0E8, 0x151D18)
        case .lavender: return Color.dyn(0xF2EFF9, 0x1B1722)
        case .sunset: return Color.dyn(0xFAF0EA, 0x211610)
        case .graphite: return Color.dyn(0xEEEFEF, 0x111214)
        case .mint: return Color.dyn(0xE8F5F0, 0x101D19)
        case .sand: return Color.dyn(0xF4EDE2, 0x1C1711)
        }
    }

    var otherInk: Color {
        switch self {
        case .liquidGlass: return Color(hex: 0x0A0B0C)
        case .whatsapp: return Color.dyn(0x17191C, 0xEDF1EE)
        default: return Color.dyn(0x17201C, 0xF2F6F3)
        }
    }

    var otherSecondaryInk: Color {
        switch self {
        case .liquidGlass:
            return Color(hex: 0x111315).opacity(0.68)
        case .whatsapp:
            return Color.dyn(0x666A71, 0xB0B3B8)
        default:
            return Color.dyn(0x66706A, 0xB8C1BC)
        }
    }

    var panelInk: Color {
        self == .liquidGlass
            ? Color(hex: 0x0A0B0C)
            : Color.dyn(0x303934, 0xE7ECE8)
    }

    var panelSecondaryInk: Color {
        self == .liquidGlass
            ? Color(hex: 0x111315).opacity(0.68)
            : Color.dyn(0x72767D, 0x9EA7A2)
    }

    var selectionInk: Color {
        self == .liquidGlass
            ? Color(hex: 0x0A0B0C)
            : Color.dyn(0x1D5D50, 0x79D9BE)
    }

    var previewBorder: Color {
        self == .liquidGlass
            ? Color.black.opacity(0.10)
            : Color.dyn(0x18221D, 0xE9F0EC)
    }

    var bubbleBorder: Color {
        switch self {
        case .liquidGlass: return Color.white.opacity(0.66)
        case .whatsapp: return Color.dyn(0x8E9198, 0xA0A3A8)
        default: return Color.dyn(0x9AA59F, 0x8D9691)
        }
    }

    var bubbleSheen: Color {
        switch self {
        case .whatsapp: return Color.dyn(0x151515, 0x151515)
        case .liquidGlass: return Color.dyn(0xFFFFFF, 0xFFFFFF)
        default: return Color.dyn(0xFFFFFF, 0xFFFFFF)
        }
    }

    var previewMessageInk: Color {
        self == .liquidGlass
            ? Color(hex: 0x0A0B0C)
            : Color.dyn(0x17201C, 0xF2F6F3)
    }

    var previewTimeInk: Color {
        self == .liquidGlass
            ? Color(hex: 0x151719).opacity(0.66)
            : Color.dyn(0x707873, 0x9BA39E)
    }

    var isDarkPreview: Bool {
        switch self {
        case .midnight, .graphite:
            return true
        default:
            return false
        }
    }
}

enum AdaptiveLinkColor {
    static let onDarkBubble = UIColor.white
    static let onLightBubble = UIColor(hex: 0x001133)

    static func best(on background: UIColor) -> UIColor {
        let lightContrast = contrast(onDarkBubble, background)
        let darkContrast = contrast(onLightBubble, background)
        return lightContrast >= darkContrast ? onDarkBubble : onLightBubble
    }

    private static func contrast(_ foreground: UIColor,
                                 _ background: UIColor) -> CGFloat {
        let first = relativeLuminance(foreground)
        let second = relativeLuminance(background)
        let high = max(first, second)
        let low = min(first, second)
        return (high + 0.05) / (low + 0.05)
    }

    private static func relativeLuminance(_ color: UIColor) -> CGFloat {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard color.getRed(
            &red,
            green: &green,
            blue: &blue,
            alpha: &alpha
        ) else {
            return 0
        }
        func linear(_ value: CGFloat) -> CGFloat {
            value <= 0.04045
                ? value / 12.92
                : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red)
            + 0.7152 * linear(green)
            + 0.0722 * linear(blue)
    }
}

final class ChatThemeStore: ObservableObject {
    static let shared = ChatThemeStore()

    @Published private(set) var version = 0
    @Published private(set) var currentPreset: ChatAppearancePreset = .whatsapp
    private var activeChatId = ""

    private init() {}

    private func key(_ chatId: String) -> String {
        "chris.chatTheme." + (chatId.isEmpty ? "global" : chatId)
    }

    func activate(_ chatId: String) {
        guard activeChatId != chatId else { return }
        activeChatId = chatId
        currentPreset = loadPreset(chatId)
        version &+= 1
    }

    func refresh(_ chatId: String) {
        let next = loadPreset(chatId)
        activeChatId = chatId
        currentPreset = next
        // 全屏主题页会盖住聊天页，底层可能漏掉选择时的刷新。
        // 关闭主题页时无条件广播一次，保证回来的第一帧就是新背景和新气泡色。
        version &+= 1
    }

    func selected(chatId: String = "") -> ChatAppearancePreset {
        let id = chatId.isEmpty ? activeChatId : chatId
        if id == activeChatId { return currentPreset }
        return loadPreset(id)
    }

    func hasExplicitSelection(chatId: String = "") -> Bool {
        let id = chatId.isEmpty ? activeChatId : chatId
        return UserDefaults.standard.object(forKey: key(id)) != nil
    }

    /// 主题是有意选择的一套完整外观；旧的全局/单聊壁纸仍保留，
    /// 但主题使用期间不能反过来盖住主题自带背景。
    func prefersBundledBackground(chatId: String) -> Bool {
        let id = chatId.isEmpty ? activeChatId : chatId
        guard !id.isEmpty else { return false }
        return UserDefaults.standard.object(forKey: key(id)) != nil
    }

    private func loadPreset(_ chatId: String) -> ChatAppearancePreset {
        let storageKey = key(chatId)
        let raw = UserDefaults.standard.string(forKey: storageKey) ?? ""
        if raw == ChatAppearancePreset.liquidGlass.rawValue {
            UserDefaults.standard.removeObject(forKey: storageKey)
            return .whatsapp
        }
        return ChatAppearancePreset(rawValue: raw).flatMap {
            ChatAppearancePreset.allCases.contains($0) ? $0 : nil
        } ?? .whatsapp
    }

    func set(_ preset: ChatAppearancePreset, chatId: String = "") {
        let id = chatId.isEmpty ? activeChatId : chatId
        let offered = ChatAppearancePreset.allCases.contains(preset)
            ? preset : .whatsapp
        UserDefaults.standard.set(offered.rawValue, forKey: key(id))
        if id == activeChatId {
            currentPreset = offered
        }
        version &+= 1
    }

    /// 用户主动选择壁纸后，必须撤销主题覆盖，否则聊天页会继续优先走主题背景。
    func clear(chatId: String = "") {
        let id = chatId.isEmpty ? activeChatId : chatId
        guard !id.isEmpty else { return }
        UserDefaults.standard.removeObject(forKey: key(id))
        if id == activeChatId {
            currentPreset = .whatsapp
        }
        version &+= 1
    }

    func clearAll() {
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys
        where key.hasPrefix("chris.chatTheme.") {
            defaults.removeObject(forKey: key)
        }
        currentPreset = .whatsapp
        version &+= 1
    }
}

struct ChatThemePickerView: View {
    let chatId: String

    @ObservedObject private var store = ChatThemeStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var previewPreset: ChatAppearancePreset = .whatsapp

    private var selected: ChatAppearancePreset {
        previewPreset
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ChatThemeHeroCard(preset: selected)
                        .listRowInsets(EdgeInsets(
                            top: 12,
                            leading: 16,
                            bottom: 16,
                            trailing: 16
                        ))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Section {
                    ForEach(ChatAppearancePreset.allCases) { preset in
                        themeRow(preset, isSelected: selected == preset)
                            .listRowInsets(EdgeInsets(
                                top: 7,
                                leading: 12,
                                bottom: 7,
                                trailing: 12
                            ))
                    }
                } header: {
                    HStack(alignment: .firstTextBaseline) {
                        Text(Tr("主题"))
                        Spacer(minLength: 12)
                        Text("\(ChatAppearancePreset.allCases.count)")
                            .font(.caption.monospacedDigit().weight(.medium))
                            .foregroundStyle(.tertiary)
                    }
                }

                Section {
                    Button {
                        select(.whatsapp)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.tint)
                                .frame(width: 28)
                            Text(Tr("恢复默认主题"))
                                .foregroundStyle(.primary)
                            Spacer(minLength: 8)
                            if selected == .whatsapp {
                                Text(Tr("当前"))
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(
                        selected == .whatsapp
                            && store.hasExplicitSelection(chatId: chatId)
                    )
                    .accessibilityHint(Tr("恢复默认黑白主题"))
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
            .navigationTitle(Tr("聊天主题"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Tr("完成")) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                previewPreset = store.selected(chatId: chatId)
            }
        }
    }

    private func select(_ preset: ChatAppearancePreset) {
        let hasStoredSelection = store.hasExplicitSelection(
            chatId: chatId
        )
        guard selected != preset || !hasStoredSelection else { return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.90)) {
            previewPreset = preset
            store.set(preset, chatId: chatId)
        }
        UISelectionFeedbackGenerator().selectionChanged()
    }

    private func themeRow(_ preset: ChatAppearancePreset,
                          isSelected: Bool) -> some View {
        Button {
            select(preset)
        } label: {
            HStack(spacing: 14) {
                ChatThemeMiniature(preset: preset)
                    .frame(width: 68, height: 92)
                    .shadow(
                        color: Color.black.opacity(isSelected ? 0.13 : 0.07),
                        radius: isSelected ? 8 : 4,
                        y: isSelected ? 3 : 2
                    )

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 7) {
                        Text(preset.title)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                        if isSelected {
                            Text(Tr("使用中"))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(preset.selectionInk)
                                .padding(.horizontal, 6)
                                .frame(height: 18)
                                .background(
                                    preset.selectionInk.opacity(0.10),
                                    in: Capsule()
                                )
                        }
                    }
                    Text(preset.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)

                    HStack(spacing: 5) {
                        paletteDot(preset.other)
                        paletteDot(preset.mine)
                        paletteDot(preset.panel)
                        Spacer(minLength: 4)
                    }
                }

                Spacer(minLength: 8)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 19, weight: .medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(
                        isSelected ? preset.selectionInk : Color.secondary.opacity(0.42)
                    )
                    .frame(width: 24, height: 24)
                .accessibilityHidden(true)
            }
            .frame(minHeight: 106)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(preset.title)
        .accessibilityValue(isSelected ? Tr("已选择") : "")
    }

    private func paletteDot(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .frame(width: 9, height: 9)
            .overlay {
                Circle()
                    .stroke(Color.primary.opacity(0.10), lineWidth: 0.5)
            }
    }
}

private struct ChatThemeHeroCard: View {
    let preset: ChatAppearancePreset

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(preset.selectionInk.opacity(0.11))
                    Image(systemName: preset.symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(preset.selectionInk)
                }
                .frame(width: 42, height: 42)

                VStack(alignment: .leading, spacing: 3) {
                    Text(preset.title)
                        .font(.headline.weight(.semibold))
                    Text(preset.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                Text(Tr("正在使用"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(preset.selectionInk)
                    .padding(.horizontal, 10)
                    .frame(height: 25)
                    .background(preset.selectionInk.opacity(0.10), in: Capsule())
            }

            ChatThemePreviewChat(preset: preset)
                .frame(height: 232)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(preset.previewBorder.opacity(0.12), lineWidth: 0.6)
            }
            .shadow(color: Color.black.opacity(0.10), radius: 8, y: 3)

            HStack(spacing: 16) {
                swatch(Tr("对方"), preset.other)
                swatch(Tr("自己"), preset.mine)
                swatch(Tr("输入区"), preset.panel)
            }
        }
        .padding(16)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.primary.opacity(0.055), lineWidth: 0.6)
        }
        .accessibilityElement(children: .combine)
    }

    private func swatch(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 6) {
            Group {
                if preset == .liquidGlass {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        showsEdge: true,
                        clear: true,
                        tint: nil,
                        liquid: true
                    )
                    .environment(\.colorScheme, .light)
                } else {
                    Circle().fill(color)
                }
            }
                .frame(width: 12, height: 12)
                .overlay(Circle().stroke(Color.primary.opacity(0.10), lineWidth: 0.5))
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ChatThemePreviewChat: View {
    let preset: ChatAppearancePreset

    var body: some View {
        ZStack {
            ChatThemeBackdrop(preset: preset)

            VStack(spacing: 0) {
                HStack(spacing: 9) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .semibold))
                    Circle()
                        .fill(preset == .liquidGlass
                              ? Color.white.opacity(0.34)
                              : preset.other)
                        .frame(width: 27, height: 27)
                        .overlay {
                            Image(systemName: "person.fill")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(preset.otherInk.opacity(0.55))
                        }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(Tr("周末有空吗"))
                            .font(.system(size: 13, weight: .semibold))
                        Text(Tr("在线"))
                            .font(.system(size: 9.5, weight: .medium))
                            .opacity(0.62)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "video")
                    Image(systemName: "phone")
                        .padding(.leading, 5)
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(preset.previewMessageInk)
                .padding(.horizontal, 13)
                .frame(height: 48)
                .background {
                    if preset == .liquidGlass {
                        NativeMediaGlassSurface(
                            shape: AnyShape(Rectangle()),
                            interactive: false,
                            showsEdge: false,
                            clear: true,
                            tint: nil
                        )
                        .environment(\.colorScheme, .light)
                    } else {
                        Rectangle().fill(.ultraThinMaterial)
                    }
                }

                VStack(spacing: 9) {
                    Text(Tr("今天 14:32"))
                        .font(.system(size: 9.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(preset.previewTimeInk)
                        .padding(.top, 2)

                    HStack(alignment: .bottom, spacing: 7) {
                        Circle()
                            .fill(preset == .liquidGlass
                                  ? Color.white.opacity(0.34)
                                  : preset.other)
                            .frame(width: 25, height: 25)
                            .overlay {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 10))
                                    .foregroundStyle(preset.otherInk.opacity(0.52))
                            }
                        bubble(
                            Tr("有，晚点联系你。"),
                            mine: false
                        )
                        Spacer(minLength: 28)
                    }
                    .padding(.horizontal, 11)

                    HStack {
                        Spacer(minLength: 46)
                        bubble(
                            Tr("好，到了告诉你"),
                            mine: true
                        )
                    }
                    .padding(.horizontal, 11)

                    Spacer(minLength: 3)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                HStack(spacing: 7) {
                    Image(systemName: "face.smiling")
                    Image(systemName: "plus")
                    Text(Tr("输入消息"))
                        .font(.system(size: 13))
                        .foregroundStyle(preset.panelSecondaryInk)
                    Spacer()
                    Circle()
                        .fill(preset == .liquidGlass
                              ? Color(hex: 0x111314)
                              : preset.mine)
                        .frame(width: 26, height: 26)
                        .overlay {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                        }
                }
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(preset.panelInk)
                .padding(.horizontal, 12)
                .frame(height: 42)
                .background {
                    if preset == .liquidGlass {
                        NativeMediaGlassSurface(
                            shape: AnyShape(
                                RoundedRectangle(
                                    cornerRadius: 18,
                                    style: .continuous
                                )
                            ),
                            interactive: true,
                            showsEdge: true,
                            clear: true,
                            tint: nil,
                            liquid: true
                        )
                        .environment(\.colorScheme, .light)
                    } else {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(preset.panel.opacity(0.92))
                    }
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(preset.previewBorder.opacity(0.08), lineWidth: 0.5)
                }
                .padding(.horizontal, 9)
                .padding(.bottom, 8)
            }
        }
    }

    private func bubble(_ text: String, mine: Bool) -> some View {
        let fill = mine ? preset.mine : preset.other
        let ink = mine ? preset.mineInk : preset.otherInk
        return HStack(spacing: 5) {
            Text(text)
                .font(.system(size: 13))
            Text("14:32")
                .font(.system(size: 8.5, weight: .medium).monospacedDigit())
                .foregroundStyle(ink.opacity(0.60))
                .padding(.top, 4)
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background {
            if preset == .liquidGlass {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                    ),
                    interactive: false,
                    showsEdge: true,
                    clear: true,
                    tint: nil,
                    liquid: true
                )
                .environment(\.colorScheme, .light)
            } else {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(fill)
            }
        }
        .overlay {
            if preset != .liquidGlass {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .stroke(
                        (mine
                            ? preset.bubbleSheen.opacity(0.10)
                            : preset.bubbleBorder.opacity(0.20)),
                        lineWidth: 0.5
                    )
            }
        }
    }
}

private struct ChatThemeMiniature: View {
    let preset: ChatAppearancePreset

    var body: some View {
        ZStack {
            preset.previewBackground

            VStack(spacing: 0) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 5.5, weight: .semibold))
                    Circle()
                        .fill(preset == .liquidGlass
                              ? Color.white.opacity(0.28)
                              : preset.other)
                        .frame(width: 10, height: 10)
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(preset.previewMessageInk.opacity(0.52))
                        .frame(width: 22, height: 3)
                    Spacer(minLength: 0)
                }
                .foregroundStyle(preset.previewMessageInk)
                .padding(.horizontal, 6)
                .frame(height: 18)
                .background {
                    if preset == .liquidGlass {
                        Rectangle().fill(Color.white.opacity(0.22))
                    } else {
                        Rectangle().fill(.ultraThinMaterial)
                    }
                }

                VStack(spacing: 5) {
                    Text("14:32")
                        .font(.system(size: 5.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(preset.previewTimeInk)

                    HStack(alignment: .bottom, spacing: 3) {
                        Circle()
                            .fill(preset == .liquidGlass
                                  ? Color.white.opacity(0.28)
                                  : preset.other)
                            .frame(width: 8, height: 8)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(preset == .liquidGlass
                                  ? Color.white.opacity(0.24)
                                  : preset.other)
                            .frame(width: 31, height: 15)
                            .overlay {
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .stroke(preset.bubbleBorder.opacity(0.18), lineWidth: 0.35)
                            }
                        Spacer(minLength: 0)
                    }

                    HStack {
                        Spacer(minLength: 12)
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(preset == .liquidGlass
                                  ? Color.white.opacity(0.22)
                                  : preset.mine)
                            .frame(width: 33, height: 15)
                            .overlay {
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .stroke(preset.bubbleSheen.opacity(0.10), lineWidth: 0.35)
                            }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 6)
                .padding(.top, 7)
                .frame(maxHeight: .infinity)

                HStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(preset.panel)
                    Circle()
                        .fill(preset == .liquidGlass
                              ? Color(hex: 0x111314)
                              : preset.mine)
                        .frame(width: 10, height: 10)
                }
                .frame(height: 16)
                .padding(.horizontal, 5)
                .padding(.bottom, 5)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(preset.previewBorder.opacity(0.14), lineWidth: 0.6)
        }
    }
}

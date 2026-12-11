import SwiftUI
import UIKit

enum ChatAppearancePreset: String, CaseIterable, Identifiable {
    case whatsapp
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

    var title: String {
        switch self {
        case .whatsapp: return Tr("黑白")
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
        case .whatsapp: return Tr("原生黑白画布与绿色收发层级")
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
        case .whatsapp: return Color.dyn(0x245D55, 0x205D55)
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

    var other: Color {
        switch self {
        case .whatsapp: return Color.dyn(0xF6F7F4, 0x242628)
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
        case .aurora: return Color.dyn(0xF1F8F7, 0x04090A)
        case .porcelain: return Color.dyn(0xF1F3F4, 0x090A0B)
        case .olive: return Color.dyn(0xF4F3EC, 0x090A07)
        case .champagne: return Color.dyn(0xF7F3E9, 0x070605)
        case .midnight: return Color.dyn(0xF2F2F7, 0x000000)
        case .rose: return Color.dyn(0xF8F0F3, 0x090607)
        case .ocean: return Color.dyn(0xEFF6FA, 0x00131F)
        case .sage: return Color.dyn(0xEDF3ED, 0x08110C)
        case .lavender: return Color.dyn(0xF3F0FA, 0x09070D)
        case .sunset: return Color.dyn(0xFAF1EC, 0x0D0705)
        case .graphite: return Color.dyn(0xF2F2F2, 0x000000)
        case .mint: return Color.dyn(0xEBF7F3, 0x06110E)
        case .sand: return Color.dyn(0xF5EFE5, 0x0D0A07)
        }
    }

    var panel: Color {
        switch self {
        case .whatsapp: return Color.dyn(0xF0F2F5, 0x1C1C1E)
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
        case .whatsapp: return Color(hex: 0xFFFFFF)
        case .aurora: return Color(hex: 0xEAF5F3)
        case .porcelain: return Color(hex: 0xF2F4F5)
        case .olive: return Color(hex: 0xF1F0E7)
        case .champagne: return Color(hex: 0xF3EBDD)
        case .midnight: return Color(hex: 0x050505)
        case .rose: return Color(hex: 0xF8EDF1)
        case .ocean: return Color(hex: 0xE7F2F8)
        case .sage: return Color(hex: 0xE8F0E8)
        case .lavender: return Color(hex: 0xF2EFF9)
        case .sunset: return Color(hex: 0xFAF0EA)
        case .graphite: return Color(hex: 0x080808)
        case .mint: return Color(hex: 0xE8F5F0)
        case .sand: return Color(hex: 0xF4EDE2)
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

    private func loadPreset(_ chatId: String) -> ChatAppearancePreset {
        let raw = UserDefaults.standard.string(forKey: key(chatId)) ?? ""
        return ChatAppearancePreset(rawValue: raw) ?? .whatsapp
    }

    func set(_ preset: ChatAppearancePreset, chatId: String = "") {
        let id = chatId.isEmpty ? activeChatId : chatId
        UserDefaults.standard.set(preset.rawValue, forKey: key(id))
        if id == activeChatId {
            currentPreset = preset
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
                        .listRowInsets(EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Section {
                    ForEach(ChatAppearancePreset.allCases) { preset in
                        themeRow(preset, isSelected: selected == preset)
                    }
                } header: {
                    Text(Tr("主题"))
                } footer: {
                    Text(Tr("主题会同时应用到聊天背景、上下遮罩、收发气泡和输入区，返回聊天后立即生效。"))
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
                    .disabled(selected == .whatsapp)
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
        guard selected != preset else { return }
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
                    .frame(width: 58, height: 82)

                VStack(alignment: .leading, spacing: 4) {
                    Text(preset.title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(preset.subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                Group {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.tint)
                    } else {
                        Color.clear
                    }
                }
                .frame(width: 22, height: 22)
                .accessibilityHidden(true)
            }
            .frame(minHeight: 88)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(preset.title)
        .accessibilityValue(isSelected ? Tr("已选择") : "")
    }
}

private struct ChatThemeHeroCard: View {
    let preset: ChatAppearancePreset

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(preset.mine.opacity(0.13))
                    Image(systemName: preset.symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(preset.mine)
                }
                .frame(width: 42, height: 42)

                VStack(alignment: .leading, spacing: 3) {
                    Text(preset.title)
                        .font(.headline)
                    Text(preset.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                Text(Tr("当前"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(preset.mine)
                    .padding(.horizontal, 9)
                    .frame(height: 24)
                    .background(preset.mine.opacity(0.11), in: Capsule())
            }

            ZStack {
                ChatThemeBackdrop(preset: preset)

                VStack(spacing: 9) {
                    HStack {
                        Text(preset.title)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.35), radius: 3, y: 1)
                        Spacer()
                        Image(systemName: "ellipsis")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.92))
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 10)

                    HStack(alignment: .bottom, spacing: 7) {
                        Circle()
                            .fill(preset.other)
                            .frame(width: 24, height: 24)
                            .overlay {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                        Text(Tr("周末有空吗？"))
                            .font(.subheadline)
                            .foregroundStyle(Color.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(preset.other, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                        Spacer(minLength: 34)
                    }
                    .padding(.horizontal, 12)

                    HStack {
                        Spacer(minLength: 52)
                        Text(Tr("有，晚点联系你。"))
                            .font(.subheadline)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                LinearGradient(
                                    colors: [preset.mine, preset.mine.opacity(0.82)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: RoundedRectangle(cornerRadius: 15, style: .continuous)
                            )
                    }
                    .padding(.horizontal, 12)

                    HStack(spacing: 7) {
                        Image(systemName: "face.smiling")
                        Image(systemName: "plus")
                        Text(Tr("输入消息"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Circle()
                            .fill(preset.mine)
                            .frame(width: 23, height: 23)
                            .overlay {
                                Image(systemName: "arrow.up")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                    }
                    .font(.system(size: 16, weight: .medium))
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .background(preset.panel, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                }
            }
            .frame(height: 216)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 0.6)
            }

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
            Circle()
                .fill(color)
                .frame(width: 12, height: 12)
                .overlay(Circle().stroke(Color.primary.opacity(0.10), lineWidth: 0.5))
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ChatThemeMiniature: View {
    let preset: ChatAppearancePreset

    var body: some View {
        ZStack {
            preset.previewBackground

            RadialGradient(
                colors: [preset.mine.opacity(0.20), Color.clear],
                center: UnitPoint(x: 0.88, y: 0.08),
                startRadius: 1,
                endRadius: 64
            )

            VStack(spacing: 5) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(preset.mine)
                        .frame(width: 7, height: 7)
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(Color.primary.opacity(0.14))
                        .frame(width: 22, height: 4)
                    Spacer(minLength: 0)
                }

                HStack(alignment: .bottom, spacing: 3) {
                    Circle()
                        .fill(preset.other)
                        .frame(width: 7, height: 7)
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(preset.other)
                        .frame(width: 27, height: 12)
                    Spacer(minLength: 0)
                }

                HStack {
                    Spacer(minLength: 15)
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(preset.mine)
                        .frame(width: 27, height: 12)
                }

                Spacer(minLength: 0)

                HStack(spacing: 3) {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(preset.panel)
                    Circle()
                        .fill(preset.mine)
                        .frame(width: 8, height: 8)
                }
                .frame(height: 12)
            }
            .padding(6)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Color.primary.opacity(0.10), lineWidth: 0.6)
        }
    }
}

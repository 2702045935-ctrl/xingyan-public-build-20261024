import SwiftUI
import UIKit

/// 聊天只保留系统黑白外观；壁纸与模糊效果由聊天背景设置独立管理。
enum ChatAppearancePreset: String, Equatable {
    case whatsapp

    var canvas: Color { Color.dyn(0xFFFFFF, 0x151517) }
    var panel: Color { Color.dyn(0xF2F2F7, 0x1C1C1E) }
    var mine: Color { Color.dyn(0x007AFF, 0x0A84FF) }
    var other: Color { Color.dyn(0xE9E9EB, 0x222222) }
    var otherTop: Color { Color.dyn(0xF1F1F3, 0x29292B) }
    var otherBottom: Color { Color.dyn(0xE5E5E8, 0x1F1F21) }
    var mineInk: Color { Color.dyn(0xFFFFFF, 0xFFFFFF) }
    var mineSecondaryInk: Color { Color.dyn(0xEAF4FF, 0xEAF4FF) }
    var otherInk: Color { Color.dyn(0x000000, 0xEDF1EE) }
    var otherSecondaryInk: Color { Color.dyn(0x8E8E93, 0xB0B3B8) }
    var panelInk: Color { Color.dyn(0x000000, 0xE7ECE8) }
    var panelSecondaryInk: Color { Color.dyn(0x8E8E93, 0x9EA7A2) }
    var bubbleBorder: Color { Color.dyn(0x8E9198, 0xA0A3A8) }
    var bubbleSheen: Color { Color.dyn(0x151515, 0x151515) }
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

    private func legacyKey(_ chatId: String) -> String {
        "chris.chatTheme." + (chatId.isEmpty ? "global" : chatId)
    }

    private func removeLegacySelection(_ chatId: String) {
        guard !chatId.isEmpty else { return }
        let key = legacyKey(chatId)
        guard UserDefaults.standard.object(forKey: key) != nil else { return }
        UserDefaults.standard.removeObject(forKey: key)
    }

    func activate(_ chatId: String) {
        removeLegacySelection(chatId)
        guard activeChatId != chatId else { return }
        activeChatId = chatId
        // Chat now has one fixed system appearance. Switching the active
        // conversation must not publish a theme change on every view init:
        // two mounted chats (main + notification PiP) would otherwise keep
        // invalidating each other during SwiftUI body evaluation.
        if currentPreset != .whatsapp {
            currentPreset = .whatsapp
            version &+= 1
        }
    }

    func refresh(_ chatId: String) {
        removeLegacySelection(chatId)
        activeChatId = chatId
        currentPreset = .whatsapp
        version &+= 1
    }

    func selected(chatId: String = "") -> ChatAppearancePreset {
        .whatsapp
    }

    func prefersBundledBackground(chatId: String) -> Bool {
        false
    }

    func clear(chatId: String = "") {
        removeLegacySelection(chatId)
        currentPreset = .whatsapp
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

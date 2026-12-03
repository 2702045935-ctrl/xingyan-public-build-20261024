import SwiftUI
import UIKit

enum ChatMessageSurface {
    static var cardWidth: CGFloat {
        let typeScale = UIFontMetrics(forTextStyle: .body)
            .scaledValue(for: 17) / 17
        let requestedScale = min(
            1.28,
            max(1, max(typeScale, max(AppFontPrefs.scale, CareMode.scale)))
        )
        let base = min(252, max(228, L.width * 0.64))
        let available = max(
            220,
            L.width - L.msgPad * 2 - L.chatAvatar
                - max(10, L.chatGapMsg) - 8
        )
        return floor(min(available, base * requestedScale))
    }
    static let cardPadding: CGFloat = 12
    static let cardRadius: CGFloat = 14
    static let innerRadius: CGFloat = 10
    static let mediaRadius: CGFloat = 10
    static let gridRadius: CGFloat = 9
    static let iconSide: CGFloat = 30
    static let compactHeight: CGFloat = 68

    static var cardFill: Color {
        C.cardBg
    }

    static func cardFill(mine _: Bool) -> Color {
        cardFill
    }

    static var cardBorder: Color {
        Color.dyn(0xE7E7E8, 0x343436)
    }
}

extension WeChatMessageCard {
    init(width: CGFloat = ChatMessageSurface.cardWidth,
         padding: CGFloat = ChatMessageSurface.cardPadding,
         mine: Bool,
         showTail: Bool,
         @ViewBuilder content: () -> Content) {
        self.init(width: width, padding: padding, content: content)
    }
}

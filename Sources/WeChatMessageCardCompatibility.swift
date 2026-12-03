import SwiftUI

enum ChatMessageSurface {
    static let cardWidth: CGFloat = 268
    static let cardPadding: CGFloat = 14
    static let cardRadius: CGFloat = 18
    static let innerRadius: CGFloat = 12
    static let mediaRadius: CGFloat = 12
    static let gridRadius: CGFloat = 10
    static let iconSide: CGFloat = 34
    static let compactHeight: CGFloat = 74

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

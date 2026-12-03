import SwiftUI

struct WeChatMessageCard<Content: View>: View {
    var width: CGFloat = ChatMessageSurface.cardWidth
    var padding: CGFloat = ChatMessageSurface.cardPadding
    let content: Content

    init(width: CGFloat = ChatMessageSurface.cardWidth,
         padding: CGFloat = ChatMessageSurface.cardPadding,
         @ViewBuilder content: () -> Content) {
        self.width = width
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(width: width, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                 style: .continuous)
                    .fill(ChatMessageSurface.cardFill)
            }
            .clipShape(RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                        style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                 style: .continuous)
                    .stroke(ChatMessageSurface.cardBorder.opacity(0.82),
                            lineWidth: 0.6)
            }
            .shadow(color: Color.black.opacity(0.055), radius: 8, y: 3)
            .contentShape(RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius,
                                           style: .continuous))
    }
}

struct WeChatMessageCardFooter: View {
    let symbol: String
    let title: String
    var trailing: String = ""

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(C.green)
                .frame(width: 24, height: 24)
                .background(C.green.opacity(0.10),
                            in: RoundedRectangle(cornerRadius: 7,
                                                 style: .continuous))
            Text(title)
                .font(pfStyled(size: 11.5, weight: .semibold))
                .lineLimit(1)
            Spacer(minLength: 5)
            if !trailing.isEmpty {
                Text(trailing)
                    .font(pfStyled(size: 10, weight: .medium))
                    .foregroundStyle(C.subLabel)
                    .padding(.horizontal, 7)
                    .frame(height: 20)
                    .background(Color.primary.opacity(0.045),
                                in: Capsule(style: .continuous))
                    .lineLimit(1)
            }
        }
        .foregroundStyle(C.subLabel)
    }
}

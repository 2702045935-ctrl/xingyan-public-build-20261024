import SwiftUI

enum SearchResultMetrics {
    static let horizontalInset: CGFloat = 14
    static let rowHorizontalPadding: CGFloat = 13
    static let rowMinHeight: CGFloat = 66
    static let avatarSide: CGFloat = 46
    static let avatarGap: CGFloat = 12
    static let dividerInset = horizontalInset + rowHorizontalPadding + avatarSide + avatarGap
    static let cardRadius: CGFloat = 13
}

struct SearchResultSectionCard<Content: View>: View {
    let title: String
    let count: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(title)
                    .font(systemTextFont(12.5, .semibold, relativeTo: .footnote))
                    .foregroundStyle(C.subLabel)
                Spacer(minLength: 0)
                Text("\(count)")
                    .font(systemTextFont(11.5, .medium, relativeTo: .caption1))
                    .foregroundStyle(C.subLabel.opacity(0.76))
                    .monospacedDigit()
            }
            .padding(.horizontal, 2)

            VStack(spacing: 0) {
                content()
            }
            .background(C.cardBg)
            .clipShape(RoundedRectangle(cornerRadius: SearchResultMetrics.cardRadius,
                                        style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: SearchResultMetrics.cardRadius,
                                 style: .continuous)
                    .stroke(C.hairline.opacity(0.56), lineWidth: 0.5)
            }
        }
        .padding(.horizontal, SearchResultMetrics.horizontalInset)
    }
}

struct SearchResultDivider: View {
    var body: some View {
        Rectangle()
            .fill(C.hairline)
            .frame(height: 0.5)
            .padding(.leading, SearchResultMetrics.dividerInset)
    }
}

import SwiftUI

enum SearchResultMetrics {
    static let horizontalInset: CGFloat = 0
    static let rowHorizontalPadding: CGFloat = 16
    static let rowMinHeight: CGFloat = 64
    static let avatarSide: CGFloat = 48
    static let avatarGap: CGFloat = 12
    static let dividerInset = horizontalInset + rowHorizontalPadding + avatarSide + avatarGap
    static let cardRadius: CGFloat = 0
}

struct SearchResultSectionCard<Content: View>: View {
    let title: String
    let count: Int
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(title)
                    .font(systemTextFont(13, .semibold, relativeTo: .footnote))
                    .foregroundStyle(C.subLabel)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .frame(height: 34)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(title) \(count)")

            VStack(spacing: 0) {
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(C.cardBg)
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

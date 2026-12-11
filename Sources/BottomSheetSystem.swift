import SwiftUI

struct BottomChoiceItem: Identifiable {
    let id: String
    let title: String
    var detail: String = ""
    let symbol: String
    var tint: Color = C.green
}

struct BottomChoiceSheet: View {
    let title: String
    let headerSymbol: String
    let items: [BottomChoiceItem]
    var showsIcons: Bool = true
    let onSelect: (String) -> Void

    @Environment(\.dismiss) private var dismiss

    static func preferredHeight(itemCount: Int) -> CGFloat {
        CGFloat(154 + max(1, itemCount) * 64)
    }

    var body: some View {
        VStack(spacing: 12) {
            Capsule()
                .fill(C.subLabel.opacity(0.24))
                .frame(width: 36, height: 4)
                .padding(.top, 8)

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    if showsIcons {
                        Image(systemName: headerSymbol)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(C.green)
                    }

                    Text(title)
                        .font(XDesign.font(.pageTitle))
                        .foregroundColor(C.label)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 17)
                .frame(height: 54)

                Divider()
                    .overlay(C.hairline.opacity(0.72))
                    .padding(.leading, 17)

                ForEach(items.indices, id: \.self) { index in
                    choiceRow(items[index])

                    if index < items.count - 1 {
                        Divider()
                            .overlay(C.hairline.opacity(0.72))
                            .padding(.leading, showsIcons ? 55 : 17)
                    }
                }
            }
            .background(
                C.cardBg,
                in: RoundedRectangle(
                    cornerRadius: XDesign.Radius.sheet,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: XDesign.Radius.sheet,
                    style: .continuous
                )
                .stroke(
                    C.hairline.opacity(0.58),
                    lineWidth: XDesign.Stroke.hairline
                )
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: XDesign.Radius.sheet,
                    style: .continuous
                )
            )
            .padding(.horizontal, XDesign.Layout.pageInset)

            Button {
                dismiss()
            } label: {
                Text(Tr("取消"))
                    .font(XDesign.font(.body))
                    .foregroundColor(C.label)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        C.cardBg,
                        in: RoundedRectangle(
                            cornerRadius: XDesign.Radius.sheet,
                            style: .continuous
                        )
                    )
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: XDesign.Radius.sheet,
                            style: .continuous
                        )
                        .stroke(
                            C.hairline.opacity(0.58),
                            lineWidth: XDesign.Stroke.hairline
                        )
                    }
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: XDesign.Radius.sheet,
                            style: .continuous
                        )
                    )
            }
            .buttonStyle(BottomChoicePressStyle())
            .padding(.horizontal, XDesign.Layout.pageInset)

            Spacer(minLength: 4)
        }
        .background(C.pageBg.ignoresSafeArea())
    }

    private func choiceRow(_ item: BottomChoiceItem) -> some View {
        Button {
            dismiss()
            DispatchQueue.main.asyncAfter(
                deadline: .now() + XDesign.Motion.control
            ) {
                onSelect(item.id)
            }
        } label: {
            HStack(spacing: 14) {
                if showsIcons {
                    Image(systemName: item.symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(item.tint)
                        .frame(width: 24)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(XDesign.font(.body))
                        .foregroundColor(C.label)
                    if !item.detail.isEmpty {
                        Text(item.detail)
                            .font(XDesign.font(.meta))
                            .foregroundColor(C.subLabel)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(C.subLabel.opacity(0.62))
            }
            .padding(.horizontal, 17)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(BottomChoicePressStyle())
    }
}

private struct BottomChoicePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed ? C.label.opacity(0.055) : Color.clear)
            .contentShape(Rectangle())
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.994,
                opacity: 0.94
            )
    }
}

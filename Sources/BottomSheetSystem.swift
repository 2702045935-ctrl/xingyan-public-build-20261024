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
                    Image(systemName: headerSymbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(C.green)

                    Text(title)
                        .font(pf(17, .semibold))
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
                            .padding(.leading, 55)
                    }
                }
            }
            .background(
                C.cardBg,
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(C.hairline.opacity(0.58), lineWidth: 0.5)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.horizontal, 16)

            Button {
                dismiss()
            } label: {
                Text(Tr("取消"))
                    .font(pf(16, .medium))
                    .foregroundColor(C.label)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        C.cardBg,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(C.hairline.opacity(0.58), lineWidth: 0.5)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(BottomChoicePressStyle())
            .padding(.horizontal, 16)

            Spacer(minLength: 4)
        }
        .background(C.pageBg.ignoresSafeArea())
    }

    private func choiceRow(_ item: BottomChoiceItem) -> some View {
        Button {
            dismiss()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                onSelect(item.id)
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: item.symbol)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(item.tint)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(pf(16, .medium))
                        .foregroundColor(C.label)
                    if !item.detail.isEmpty {
                        Text(item.detail)
                            .font(pf(12))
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
    }
}

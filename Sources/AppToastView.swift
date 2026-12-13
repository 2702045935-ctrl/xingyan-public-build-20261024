import SwiftUI

enum AppToastTone: Equatable {
    case success
    case warning
    case danger
    case info

    var tint: Color {
        switch self {
        case .success: return Color(hex: 0x30D158)
        case .warning: return Color(hex: 0xFF9F0A)
        case .danger: return Color(hex: 0xFF453A)
        case .info: return OrbitTheme.jade
        }
    }

    var symbol: String {
        switch self {
        case .success: return "checkmark"
        case .warning: return "exclamationmark"
        case .danger: return "exclamationmark"
        case .info: return "info"
        }
    }
}

struct AppToastNotice: Identifiable, Equatable {
    let id: UUID
    let title: String?
    let text: String
    let tone: AppToastTone
    let symbol: String
    let duration: TimeInterval

    init(text: String, tone: AppToastTone? = nil) {
        self.id = UUID()
        self.title = nil
        self.text = text
        let resolved = tone ?? Self.inferTone(text)
        self.tone = resolved
        self.symbol = resolved.symbol
        self.duration = resolved == .warning ? 3.0 : 2.6
    }

    init(title: String,
         message: String,
         tone: AppToastTone,
         symbol: String) {
        self.id = UUID()
        self.title = title
        self.text = message
        self.tone = tone
        self.symbol = symbol
        self.duration = tone == .warning ? 3.2 : 2.8
    }

    var accessibilityText: String {
        guard let title, !title.isEmpty else { return text }
        return title + "，" + text
    }

    private static func inferTone(_ raw: String) -> AppToastTone {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let warningHints = [
            "失败", "错误", "无法", "不能", "没保存", "未保存", "请重试",
            "暂未保存", "failed", "error", "couldn't", "unable", "try again",
            "ошиб", "не удалось"
        ]
        if warningHints.contains(where: { text.localizedCaseInsensitiveContains($0) }) {
            return .warning
        }
        let successHints = [
            "已", "成功", "完成", "换好", "更新", "保存", "上传", "设置",
            "updated", "saved", "uploaded", "complete", "готов", "обнов",
            "сохран"
        ]
        if successHints.contains(where: { text.localizedCaseInsensitiveContains($0) }) {
            return .success
        }
        return .info
    }
}

struct AppToastView: View {
    let notice: AppToastNotice

    @Environment(\.colorScheme) private var scheme
    @State private var progress: CGFloat = 1

    var body: some View {
        HStack(alignment: notice.title == nil ? .center : .top,
               spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                notice.tone.tint.opacity(
                                    scheme == .dark ? 0.28 : 0.20
                                ),
                                notice.tone.tint.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(
                        notice.tone.tint.opacity(0.24),
                        lineWidth: 0.7
                    )
                Image(systemName: notice.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(notice.tone.tint)
            }
            .frame(width: 36, height: 36)

            if let title = notice.title, !title.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(pfStyled(size: 14.5, weight: .semibold))
                        .foregroundStyle(
                            notice.tone == .danger
                                ? notice.tone.tint
                                : Color.primary
                        )
                        .lineLimit(1)
                    Text(notice.text)
                        .font(pfStyled(size: 12.5, weight: .regular))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text(notice.text)
                    .font(pfStyled(size: 15, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, notice.title == nil ? 10 : 12)
        .frame(maxWidth: min(360, max(220, L.width - 36)))
        .background {
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .fill(.ultraThinMaterial)
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .fill(C.floatingSurface)
                .opacity(scheme == .dark ? 0.86 : 0.92)
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .fill(scheme == .dark
                      ? Color(hex: 0x1C1C1E).opacity(0.12)
                      : Color.white.opacity(0.12))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 21, style: .continuous)
                .stroke(scheme == .dark
                        ? Color.white.opacity(0.10)
                        : Color.black.opacity(0.055),
                        lineWidth: 0.6)
        }
        .overlay(alignment: .bottom) {
            GeometryReader { proxy in
                Capsule()
                    .fill(notice.tone.tint.opacity(0.42))
                    .frame(
                        width: max(0, proxy.size.width * progress),
                        height: 1.5
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 4)
            .frame(height: 2)
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.34 : 0.13),
            radius: 22,
            y: 10
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(notice.accessibilityText)
        .accessibilityAddTraits(.isStaticText)
        .task(id: notice.id) {
            progress = 1
            try? await Task.sleep(nanoseconds: 20_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.linear(duration: max(0.4, notice.duration - 0.1))) {
                progress = 0
            }
        }
    }
}

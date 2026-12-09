import SwiftUI
import UIKit

/// In-app floating conversation used by notification taps. It intentionally
/// does not expose a system Picture-in-Picture control.
struct FloatingChatPiP: View {
    @EnvironmentObject private var app: AppState
    var isEnabled = true
    @AppStorage("floatingChat.nx") private var storedX = 0.80
    @AppStorage("floatingChat.ny") private var storedY = 0.30
    @AppStorage("floatingChat.anchorVersion") private var anchorVersion = 0
    @State private var dragOffset: CGSize = .zero

    private var chat: Chat? {
        guard let current = app.floatingChat else { return nil }
        return app.chats.first(where: { $0.id == current.id }) ?? current
    }

    @ViewBuilder
    var body: some View {
        if isEnabled {
            GeometryReader { proxy in
                if let chat {
                    if app.floatingChatExpanded {
                        expanded(chat: chat, in: proxy)
                    } else {
                        minimized(chat: chat, in: proxy)
                    }
                }
            }
            .animation(
                .easeOut(duration: XDesign.Motion.control),
                value: app.floatingChatExpanded
            )
            .onAppear {
                guard anchorVersion < 1 else { return }
                storedX = 0.86
                storedY = 0.30
                anchorVersion = 1
            }
        }
    }

    private func expanded(chat: Chat, in proxy: GeometryProxy) -> some View {
        let size = expandedSize(in: proxy)
        let center = resolvedCenter(
            size: size,
            in: proxy,
            x: storedX,
            y: storedY
        )
        return ChatDetailView(
            chat: chat,
            initialMessages: app.prefetched[chat.id] ?? [],
            onFloatingBack: { app.minimizeFloatingChat() }
        )
        .environmentObject(app)
        .preferredColorScheme(app.preferredScheme)
        .frame(width: size.width, height: size.height)
        .background(defaultChatCanvasColor())
        .clipShape(
            RoundedRectangle(
                cornerRadius: XDesign.Radius.sheet,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: XDesign.Radius.sheet,
                style: .continuous
            )
            .stroke(Color.white.opacity(0.14), lineWidth: XDesign.Stroke.hairline)
        }
        .shadow(
            color: Color.black.opacity(0.32),
            radius: 26,
            x: 0,
            y: 12
        )
        .position(
            x: center.x + dragOffset.width,
            y: center.y + dragOffset.height
        )
        .simultaneousGesture(
            DragGesture(minimumDistance: 16)
                .onChanged { value in
                    guard value.startLocation.y < 92 else { return }
                    dragOffset = value.translation
                }
                .onEnded { value in
                    guard value.startLocation.y < 92 else {
                        dragOffset = .zero
                        return
                    }
                    if value.translation.height > 74,
                       abs(value.translation.height) > abs(value.translation.width) {
                        dragOffset = .zero
                        app.minimizeFloatingChat()
                    } else {
                        persistCenter(
                            center: CGPoint(
                                x: center.x + value.translation.width,
                                y: center.y + value.translation.height
                            ),
                            size: size,
                            in: proxy
                        )
                        dragOffset = .zero
                    }
                }
        )
        .accessibilityLabel(Tr("悬浮会话"))
    }

    private func minimized(chat: Chat, in proxy: GeometryProxy) -> some View {
        let size = CGSize(width: 184, height: 78)
        let center = resolvedCenter(
            size: size,
            in: proxy,
            x: storedX,
            y: storedY
        )
        let unread = max(0, chat.unreadCount)
        return Button {
            app.floatingChatExpanded = true
        } label: {
            HStack(spacing: 10) {
                Avatar(
                    path: chat.avatar ?? "",
                    size: 42,
                    radius: 21,
                    circle: true
                )
                VStack(alignment: .leading, spacing: 3) {
                    Text(chat.name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text(chat.lastMessage?.preview?.isEmpty == false
                         ? (chat.lastMessage?.preview ?? "")
                         : Tr("新的消息"))
                        .font(.system(size: 11.5, weight: .regular))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                Image(systemName: "rectangle.on.rectangle")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.55))
            }
            .padding(.horizontal, 10)
            .frame(width: size.width, height: size.height)
            .background(.ultraThinMaterial, in: RoundedRectangle(
                cornerRadius: 20,
                style: .continuous
            ))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(C.hairline, lineWidth: XDesign.Stroke.hairline)
            }
            .overlay(alignment: .topTrailing) {
                if unread > 0 {
                    Text(unread > 99 ? "99+" : "\(unread)")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, unread > 9 ? 4 : 0)
                        .frame(minWidth: 17, minHeight: 17)
                        .background(
                            Color(uiColor: ChatNotificationVisual.ui),
                            in: Capsule()
                        )
                        .overlay {
                            Capsule()
                                .stroke(C.cardBg, lineWidth: 1.4)
                        }
                        .offset(x: 4, y: -4)
                }
            }
            .shadow(
                color: Color.black.opacity(0.24),
                radius: 14,
                x: 0,
                y: 7
            )
        }
        .buttonStyle(.plain)
        .position(
            x: center.x + dragOffset.width,
            y: center.y + dragOffset.height
        )
        .highPriorityGesture(
            DragGesture(minimumDistance: 10)
                .onChanged { value in
                    dragOffset = value.translation
                }
                .onEnded { value in
                    let proposed = CGPoint(
                        x: center.x + value.translation.width,
                        y: center.y + value.translation.height
                    )
                    dragOffset = .zero
                    if proposed.y > proxy.size.height - 24 {
                        app.closeFloatingChat()
                    } else {
                        persistCenter(
                            center: proposed,
                            size: size,
                            in: proxy
                        )
                    }
                }
        )
        .contextMenu {
            Button(role: .destructive) {
                app.closeFloatingChat()
            } label: {
                Label(Tr("关闭悬浮会话"), systemImage: "xmark")
            }
        }
        .accessibilityLabel(Tr("展开悬浮会话"))
    }

    private func expandedSize(in proxy: GeometryProxy) -> CGSize {
        CGSize(
            width: min(max(300, proxy.size.width - 32), 360),
            height: min(max(400, proxy.size.height * 0.54), 560)
        )
    }

    private func resolvedCenter(
        size: CGSize,
        in proxy: GeometryProxy,
        x: Double,
        y: Double
    ) -> CGPoint {
        let minX = size.width / 2 + 12
        let maxX = max(minX, proxy.size.width - size.width / 2 - 12)
        let minY = size.height / 2 + max(12, L.safeTop + 10)
        let maxY = max(
            minY,
            proxy.size.height - size.height / 2 - L.safeBottom - 58
        )
        return CGPoint(
            x: min(maxX, max(minX, proxy.size.width * x)),
            y: min(maxY, max(minY, proxy.size.height * y))
        )
    }

    private func persistCenter(
        center: CGPoint,
        size: CGSize,
        in proxy: GeometryProxy
    ) {
        let resolved = resolvedCenter(
            size: size,
            in: proxy,
            x: center.x / max(1, proxy.size.width),
            y: center.y / max(1, proxy.size.height)
        )
        withAnimation(.easeOut(duration: XDesign.Motion.press)) {
            storedX = min(1, max(0, resolved.x / max(1, proxy.size.width)))
            storedY = min(1, max(0, resolved.y / max(1, proxy.size.height)))
        }
    }
}

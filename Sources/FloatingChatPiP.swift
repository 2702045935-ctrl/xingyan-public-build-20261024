import SwiftUI
import UIKit

/// In-app floating conversation used by notification taps. It intentionally
/// does not expose a system Picture-in-Picture control.
struct FloatingChatPiP: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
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
        let size = CGSize(width: 66, height: 66)
        let center = resolvedCenter(
            size: size,
            in: proxy,
            x: storedX,
            y: storedY
        )
        let unread = max(0, chat.unreadCount)
        let motionAllowed = !reduceMotion && surfaceMotionActive
        let wake = dragOffset != .zero || unread > 0
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            app.floatingChatExpanded = true
        } label: {
            TimelineView(
                .animation(
                    minimumInterval: motionAllowed ? 1.0 / 30.0 : 1.0,
                    paused: !motionAllowed
                )
            ) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                let orbit = motionAllowed
                    ? (time * (wake ? 52 : 28)).truncatingRemainder(dividingBy: 360)
                    : 0
                let breath = motionAllowed
                    ? 1 + sin(time * (wake ? 3.1 : 1.9)) * (wake ? 0.040 : 0.026)
                    : 1
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    C.hairline.opacity(0.62),
                                    lineWidth: 0.7
                                )
                        }
                        .shadow(
                            color: Color.black.opacity(0.22),
                            radius: 12,
                            x: 0,
                            y: 6
                        )

                    Circle()
                        .stroke(
                            AngularGradient(
                                colors: wake
                                    ? [
                                        Color(uiColor: ChatNotificationVisual.ui)
                                            .opacity(0.14),
                                        Color(uiColor: ChatNotificationVisual.ui),
                                        Color.white.opacity(0.82),
                                        Color(uiColor: ChatNotificationVisual.ui)
                                            .opacity(0.14)
                                    ]
                                    : [
                                        OrbitTheme.jade.opacity(0.10),
                                        OrbitTheme.jade.opacity(0.76),
                                        Color.white.opacity(0.58),
                                        OrbitTheme.jade.opacity(0.10)
                                    ],
                                center: .center,
                                angle: .degrees(orbit)
                            ),
                            style: StrokeStyle(
                                lineWidth: wake ? 2.4 : 1.8,
                                lineCap: .round
                            )
                        )
                        .padding(2.5)
                        .rotationEffect(.degrees(orbit * 0.34))

                Avatar(
                    path: chat.avatar ?? "",
                    size: 49,
                    radius: 24.5,
                    circle: true
                )
                    .overlay {
                        Circle()
                            .stroke(Color.white.opacity(0.24), lineWidth: 0.65)
                    }

                    Image(systemName: "bubble.left.fill")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(
                            Circle().fill(
                                wake
                                    ? Color(uiColor: ChatNotificationVisual.ui)
                                    : OrbitTheme.jadeDeep
                            )
                        )
                        .overlay {
                            Circle().stroke(C.cardBg.opacity(0.88), lineWidth: 1.3)
                        }
                        .offset(x: -23, y: 22)

                    if unread > 0 {
                        RollingValueText(
                            text: unread > 99 ? "99+" : "\(unread)",
                            font: .system(size: 9, weight: .semibold),
                            color: .white,
                            height: 12
                        )
                            .padding(.horizontal, unread > 9 ? 4 : 0)
                            .frame(minWidth: 18, minHeight: 18)
                            .background(
                                Color(uiColor: ChatNotificationVisual.ui),
                                in: Capsule()
                            )
                            .overlay {
                                Capsule()
                                    .stroke(C.cardBg, lineWidth: 1.5)
                            }
                            .offset(x: 24, y: -23)
                    }
                }
                .frame(width: size.width, height: size.height)
                .scaleEffect(
                    dragOffset == .zero
                        ? breath
                        : 1.08
                )
                .animation(
                    .spring(response: 0.24, dampingFraction: 0.78),
                    value: dragOffset == .zero
                )
            }
            .frame(width: size.width, height: size.height)
            .contentShape(Circle())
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
        .accessibilityValue(chat.name)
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

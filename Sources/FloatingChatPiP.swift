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
    @AppStorage("floatingChat.splitFraction") private var splitFraction = 0.5
    @State private var dragOffset: CGSize = .zero
    @State private var expandedToFull = false
    @State private var expandedDragTranslation: CGFloat = 0
    @Namespace private var pipTransition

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
                guard anchorVersion < 2 else { return }
                storedX = 1
                storedY = 0.26
                anchorVersion = 2
            }
            .onChange(of: app.floatingChatExpanded) { expanded in
                if !expanded {
                    expandedToFull = false
                    expandedDragTranslation = 0
                    dragOffset = .zero
                } else {
                    resetSplitForPresentation()
                }
            }
            .onChange(of: app.floatingChat?.id) { _ in
                resetSplitForPresentation()
            }
        }
    }

    private func resetSplitForPresentation() {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            expandedToFull = false
            expandedDragTranslation = 0
            dragOffset = .zero
            splitFraction = 0.5
        }
    }

    private func expanded(chat: Chat, in proxy: GeometryProxy) -> some View {
        let metrics = expandedMetrics(in: proxy)
        let portrait = proxy.size.height >= proxy.size.width
        let baseHeight = expandedToFull ? metrics.full : metrics.split
        let liveHeight = min(
            metrics.full,
            max(140, baseHeight - expandedDragTranslation)
        )
        let handleHeight: CGFloat = 22
        let contentHeight = max(120, liveHeight - handleHeight)
        let size = CGSize(
            width: portrait
                ? min(proxy.size.width, 520)
                : proxy.size.width,
            height: liveHeight
        )
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: 28,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: 28,
            style: .continuous
        )
        return VStack(spacing: 0) {
            expandedGrabber
                .frame(height: handleHeight)
            ChatDetailView(
                chat: chat,
                initialMessages: app.prefetched[chat.id] ?? [],
                onFloatingBack: { app.closeFloatingChat() }
            )
            .environmentObject(app)
            .preferredColorScheme(app.preferredScheme)
            .frame(width: size.width, height: contentHeight)
        }
        .frame(width: size.width, height: size.height)
        .background(defaultChatCanvasColor())
        .clipShape(shape)
        .overlay {
            shape.stroke(
                Color.white.opacity(0.14),
                lineWidth: XDesign.Stroke.hairline
            )
        }
        .shadow(
            color: Color.black.opacity(0.28),
            radius: 28,
            x: 0,
            y: -10
        )
        .matchedGeometryEffect(id: "floating-chat-pip", in: pipTransition)
        .position(
            x: proxy.size.width / 2,
            y: proxy.size.height - size.height / 2
        )
        .simultaneousGesture(
            expandedResizeGesture(
                metrics: metrics,
                baseHeight: baseHeight
            )
        )
        .accessibilityLabel(Tr("悬浮会话"))
    }

    private var expandedGrabber: some View {
        ZStack {
            Capsule(style: .continuous)
                .fill(Color.primary.opacity(0.24))
                .frame(width: 38, height: 5)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .accessibilityHidden(true)
    }

    private func expandedResizeGesture(
        metrics: ExpandedMetrics,
        baseHeight: CGFloat
    ) -> some Gesture {
        DragGesture(minimumDistance: 14)
            .onChanged { value in
                guard value.startLocation.y < 92,
                      abs(value.translation.height)
                        >= abs(value.translation.width) else { return }
                expandedDragTranslation = value.translation.height
            }
            .onEnded { value in
                guard value.startLocation.y < 92,
                      abs(value.translation.height)
                        >= abs(value.translation.width) else {
                    expandedDragTranslation = 0
                    return
                }
                let releasedHeight = baseHeight - value.translation.height
                let strongDownFlick = value.translation.height > 80
                    && value.predictedEndTranslation.height > 180
                let shouldMinimize = releasedHeight < metrics.minimum - 80
                    || (baseHeight <= metrics.split + 1 && strongDownFlick)
                if shouldMinimize {
                    expandedDragTranslation = 0
                    withAnimation(
                        .interactiveSpring(
                            response: 0.30,
                            dampingFraction: 0.88
                        )
                    ) {
                        expandedToFull = false
                    }
                    UIImpactFeedbackGenerator(style: .soft)
                        .impactOccurred(intensity: 0.72)
                    app.minimizeFloatingChat()
                    return
                }
                let shouldFull = releasedHeight >= metrics.full - 12
                    || (value.predictedEndTranslation.height < -260
                        && releasedHeight > (metrics.minimum + metrics.full) * 0.55)
                let resolvedHeight = shouldFull
                    ? metrics.full
                    : min(
                        metrics.full,
                        max(metrics.minimum, releasedHeight)
                    )
                let ratioChanged = abs(
                    resolvedHeight / max(1, metrics.availableHeight)
                        - CGFloat(splitFraction)
                ) > 0.002
                if shouldFull != expandedToFull || ratioChanged {
                    UIImpactFeedbackGenerator(style: .light)
                        .impactOccurred(intensity: 0.72)
                }
                withAnimation(
                    .interactiveSpring(
                        response: 0.34,
                        dampingFraction: 0.86,
                        blendDuration: 0.04
                    )
                ) {
                    expandedToFull = shouldFull
                    if !shouldFull {
                        splitFraction = Double(
                            resolvedHeight / max(1, metrics.availableHeight)
                        )
                    }
                    expandedDragTranslation = 0
                }
            }
    }

    private func minimized(chat: Chat, in proxy: GeometryProxy) -> some View {
        let size = CGSize(width: 152, height: 86)
        let center = resolvedCenter(
            size: size,
            in: proxy,
            x: storedX,
            y: storedY
        )
        let unread = max(0, chat.unreadCount)
        let preview = (chat.lastMessage?.preview ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            app.floatingChatExpanded = true
        } label: {
            ZStack(alignment: .topTrailing) {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                    ),
                    interactive: true,
                    showsEdge: true
                )

                HStack(spacing: 10) {
                    Avatar(
                        path: chat.avatar ?? "",
                        size: 42,
                        radius: 21,
                        circle: true
                    )
                    .overlay {
                        Circle().stroke(
                            Color.primary.opacity(0.10),
                            lineWidth: 0.6
                        )
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(chat.name)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Text(preview.isEmpty ? Tr("继续聊天") : preview)
                            .font(.system(size: 11.5, weight: .regular))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if unread > 0 {
                    Text(UnreadBadgeText.value(unread))
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, unread > 9 ? 5 : 0)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(
                            Color(uiColor: ChatNotificationVisual.ui),
                            in: Capsule()
                        )
                        .overlay {
                            Capsule().stroke(.white.opacity(0.22), lineWidth: 0.6)
                        }
                        .offset(x: -6, y: 6)
                }
            }
            .padding(10)
            .frame(width: size.width, height: size.height)
            .clipShape(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.16), lineWidth: 0.7)
            }
            .shadow(
                color: Color.black.opacity(0.28),
                radius: 18,
                x: 0,
                y: 9
            )
            .scaleEffect(dragOffset == .zero ? 1 : 1.025)
            .animation(
                .interactiveSpring(response: 0.22, dampingFraction: 0.90),
                value: dragOffset == .zero
            )
            .frame(width: size.width, height: size.height)
            .contentShape(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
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
        .accessibilityValue(chat.name)
    }

    private struct ExpandedMetrics {
        /// Continuous bottom-pane split ratio plus the immersive full-height mode.
        let minimum: CGFloat
        let split: CGFloat
        let full: CGFloat
        let availableHeight: CGFloat
    }

    private func expandedMetrics(in proxy: GeometryProxy) -> ExpandedMetrics {
        let available = max(1, proxy.size.height)
        let portrait = proxy.size.height >= proxy.size.width
        let topClearance = portrait ? max(56, L.safeTop + 12) : 12
        let full = min(
            840,
            max(240, available - topClearance)
        )
        // The default 50/50 split must remain truly equal even in landscape,
        // where a large fixed minimum used to push the lower pane past half.
        let minimum = min(
            max(160, available * 0.24),
            max(120, full * 0.5)
        )
        let fraction = min(1, max(0.28, CGFloat(splitFraction)))
        let split = min(full, max(minimum, available * fraction))
        return ExpandedMetrics(
            minimum: minimum,
            split: split,
            full: full,
            availableHeight: available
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
        let minX = size.width / 2 + 12
        let maxX = max(minX, proxy.size.width - size.width / 2 - 12)
        let snappedX = resolved.x < proxy.size.width / 2 ? minX : maxX
        withAnimation(.easeOut(duration: XDesign.Motion.press)) {
            storedX = min(1, max(0, snappedX / max(1, proxy.size.width)))
            storedY = min(1, max(0, resolved.y / max(1, proxy.size.height)))
        }
    }
}

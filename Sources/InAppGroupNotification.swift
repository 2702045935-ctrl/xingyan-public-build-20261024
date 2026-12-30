import SwiftUI
import UIKit

struct InAppGroupNotification: Identifiable, Equatable {
    let chatId: String
    let messageId: String
    let groupName: String
    let avatar: String
    let memberIds: [String]
    let senderId: String
    let senderAvatar: String
    let senderName: String
    let preview: String
    let kindName: String
    let count: Int
    let receivedAt: Date

    var id: String { chatId }
    var isAnnouncement: Bool { kindName == "announce" }
}

extension InAppGroupNotification {
    func replacingGroupName(_ name: String) -> InAppGroupNotification {
        InAppGroupNotification(
            chatId: chatId,
            messageId: messageId,
            groupName: name,
            avatar: avatar,
            memberIds: memberIds,
            senderId: senderId,
            senderAvatar: senderAvatar,
            senderName: senderName,
            preview: preview,
            kindName: kindName,
            count: count,
            receivedAt: receivedAt
        )
    }
}

struct InAppGroupNotificationHost: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let topInset: CGFloat
    var isEnabled: Bool = true
    var onOpen: ((InAppGroupNotification) -> Void)? = nil

    @State private var dragOffset: CGFloat = 0
    @State private var openedMessageID = ""

    var body: some View {
        ZStack(alignment: .top) {
            if isEnabled, let note = app.inAppGroupNotification {
                notificationBar(note)
                    .id(note.chatId)
                    .frame(maxWidth: 560)
                    .offset(y: dragOffset)
                    .opacity(dragOpacity)
                    .transition(transition)
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 8, coordinateSpace: .local)
                            .onChanged { value in
                                guard !reduceMotion else { return }
                                dragOffset = min(0, value.translation.height)
                            }
                            .onEnded { value in
                                let shouldDismiss =
                                    value.translation.height < -24
                                    || value.predictedEndTranslation.height < -58
                                if shouldDismiss {
                                    SystemHaptics.light()
                                    app.dismissInAppGroupNotification()
                                    dragOffset = 0
                                } else {
                                    withAnimation(.spring(
                                        response: 0.28,
                                        dampingFraction: 0.86
                                    )) {
                                        dragOffset = 0
                                    }
                                }
                            }
                    )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, max(6, topInset + 6))
        .padding(.horizontal, 8)
        .ignoresSafeArea()
        .allowsHitTesting(isEnabled && app.inAppGroupNotification != nil)
        .animation(
            reduceMotion
                ? .easeOut(duration: 0.14)
                : .spring(response: 0.34, dampingFraction: 0.88),
            value: app.inAppGroupNotification?.messageId
        )
        .onChange(of: app.inAppGroupNotification?.messageId) { _ in
            openedMessageID = ""
        }
    }

    private var transition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(
            insertion: .offset(y: -64)
                .combined(with: .scale(scale: 0.985, anchor: .top))
                .combined(with: .opacity),
            removal: .offset(y: -40)
                .combined(with: .scale(scale: 0.992, anchor: .top))
                .combined(with: .opacity)
        )
    }

    private var dragOpacity: Double {
        guard !reduceMotion else { return 1 }
        let progress = abs(dragOffset) / CGFloat(110)
        return max(0.42, 1 - Double(progress))
    }

    private func notificationBar(_ note: InAppGroupNotification) -> some View {
        Button {
            guard openedMessageID != note.messageId else { return }
            openedMessageID = note.messageId
            SystemHaptics.selection()
            if let onOpen {
                app.dismissInAppGroupNotification()
                onOpen(note)
            } else {
                app.openInAppGroupNotification(note)
            }
        } label: {
            HStack(alignment: .center, spacing: 10) {
                notificationAvatar(note)
                    .frame(width: 42, height: 42)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        if note.isAnnouncement {
                            Image(systemName: "megaphone.fill")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(C.red.opacity(0.92))
                        }
                        Text(note.groupName.isEmpty
                             ? Tr("群聊")
                             : note.groupName)
                            .font(systemTextFont(
                                15,
                                .semibold,
                                relativeTo: .subheadline
                            ))
                            .foregroundStyle(C.label)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        Spacer(minLength: 6)
                        if note.count > 1 {
                            Text("\(note.count)")
                                .font(pf(10, .bold))
                                .foregroundStyle(.white)
                                .monospacedDigit()
                                .padding(.horizontal, 6)
                                .frame(minWidth: 18, minHeight: 18)
                                .background(
                                    Capsule().fill(ChatNotificationVisual.color)
                                )
                        } else {
                            Text(Tr("现在"))
                                .font(pf(10.5, .medium))
                                .foregroundStyle(
                                    adaptiveSecondaryInk.opacity(0.72)
                                )
                        }
                    }

                    Text(notificationBody(note))
                        .font(systemTextFont(
                            13,
                            .regular,
                            relativeTo: .footnote
                        ))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .multilineTextAlignment(.leading)
                        .contentTransition(.opacity)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(RoundedRectangle(
                        cornerRadius: 18,
                        style: .continuous
                    )),
                    interactive: false,
                    showsEdge: true,
                    clear: false,
                    veilStrength: scheme == .dark ? 0.27 : 0.18
                )
            }
            .shadow(
                color: Color.black.opacity(scheme == .dark ? 0.30 : 0.12),
                radius: 16,
                x: 0,
                y: 6
            )
            .contentShape(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
        }
        .buttonStyle(InAppGroupNotificationPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            Text(note.groupName.isEmpty ? Tr("群聊") : note.groupName)
                + Text("，")
                + Text(notificationBody(note))
        )
        .accessibilityAction(named: Text(Tr("关闭通知"))) {
            app.dismissInAppGroupNotification()
        }
    }

    @ViewBuilder
    private func notificationAvatar(_ note: InAppGroupNotification) -> some View {
        InAppLocalGroupAvatar(note: note, size: 42)
            .overlay(alignment: .bottomTrailing) {
                if !note.senderId.isEmpty {
                    InAppLocalAvatarArt(
                        path: note.senderAvatar,
                        size: 18,
                        fallbackName: note.senderName,
                        group: false
                    )
                    .clipShape(Circle())
                    .overlay {
                        Circle()
                            .stroke(
                                scheme == .dark
                                    ? Color(hex: 0x26282C)
                                    : Color.white,
                                lineWidth: 1.6
                            )
                    }
                    .offset(x: 2, y: 2)
                }
            }
            .frame(width: 42, height: 42)
            .accessibilityHidden(true)
    }

    private var adaptiveSecondaryInk: Color {
        Color.dyn(0x60666B, 0xB3B6BC)
    }

    private func notificationBody(_ note: InAppGroupNotification) -> String {
        let preview = note.preview
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let sender = note.senderName
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let fallback = note.isAnnouncement
            ? Tr("你收到一条群公告")
            : Tr("你收到一条群消息")
        let message = preview.isEmpty ? fallback : preview
        guard !sender.isEmpty else { return message }
        if message.hasPrefix(sender + "：")
            || message.hasPrefix(sender + ":") {
            return message
        }
        return sender + "：" + message
    }
}

private struct InAppLocalGroupAvatar: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var scheme

    let note: InAppGroupNotification
    let size: CGFloat

    private var memberIds: [String] {
        Array(note.memberIds.prefix(4))
    }

    private var usesGeneratedMosaic: Bool {
        note.avatar.isEmpty || note.avatar.contains("/uploads/group-")
    }

    var body: some View {
        Group {
            if usesGeneratedMosaic, !memberIds.isEmpty {
                mosaic
            } else {
                InAppLocalAvatarArt(
                    path: usesGeneratedMosaic ? "" : note.avatar,
                    size: size,
                    fallbackName: note.groupName,
                    group: true
                )
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay {
            Circle()
                .stroke(
                    scheme == .dark
                        ? Color.white.opacity(0.10)
                        : Color.black.opacity(0.10),
                    lineWidth: 0.55
                )
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var mosaic: some View {
        let ids = memberIds
        let gap: CGFloat = 1.15
        if ids.count == 1 {
            memberAvatar(ids[0], size: size)
        } else if ids.count == 2 {
            HStack(spacing: gap) {
                memberAvatar(ids[0], size: size, width: (size - gap) / 2,
                             height: size)
                memberAvatar(ids[1], size: size, width: (size - gap) / 2,
                             height: size)
            }
        } else if ids.count == 3 {
            let largeWidth = (size - gap) * 0.56
            let columnWidth = size - gap - largeWidth
            let rowHeight = (size - gap) / 2
            HStack(spacing: gap) {
                memberAvatar(ids[0], size: size, width: largeWidth,
                             height: size)
                VStack(spacing: gap) {
                    memberAvatar(ids[1], size: size, width: columnWidth,
                                 height: rowHeight)
                    memberAvatar(ids[2], size: size, width: columnWidth,
                                 height: rowHeight)
                }
            }
        } else {
            let tile = (size - gap) / 2
            VStack(spacing: gap) {
                HStack(spacing: gap) {
                    memberAvatar(ids[0], size: size, width: tile,
                                 height: tile)
                    memberAvatar(ids[1], size: size, width: tile,
                                 height: tile)
                }
                HStack(spacing: gap) {
                    memberAvatar(ids[2], size: size, width: tile,
                                 height: tile)
                    memberAvatar(ids[3], size: size, width: tile,
                                 height: tile)
                }
            }
        }
    }

    private func memberAvatar(_ id: String,
                              size: CGFloat,
                              width: CGFloat? = nil,
                              height: CGFloat? = nil) -> some View {
        let user = app.contact(for: id)
        return InAppLocalAvatarArt(
            path: user?.avatarPath ?? "",
            size: size,
            fallbackName: user?.name ?? "",
            group: false
        )
        .frame(width: width ?? size, height: height ?? size)
        .clipped()
    }
}

private struct InAppLocalAvatarArt: View {
    @Environment(\.colorScheme) private var scheme

    let path: String
    let size: CGFloat
    let fallbackName: String
    let group: Bool

    @State private var image: UIImage?

    init(path: String,
         size: CGFloat,
         fallbackName: String,
         group: Bool) {
        self.path = path
        self.size = size
        self.fallbackName = fallbackName
        self.group = group
        let stable = ImageCacheKey.stablePath(path)
        let seeded = stable.isEmpty
            ? nil
            : (ImageStore.shared.get(stable)
                ?? ImageStore.shared.get(ImageCacheKey.avatar(path))
                ?? ImageStore.shared.getBestAvailable(stable))
        _image = State(initialValue: seeded)
    }

    var body: some View {
        ZStack {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .saturation(1.045)
                    .brightness(0.010)
                    .contrast(1.012)
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipped()
        .task(id: path) {
            await loadFromLocalStore()
        }
    }

    private var monogram: String {
        let value = fallbackName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !value.isEmpty else { return "" }
        let words = value.split(whereSeparator: \.isWhitespace)
        if words.count > 1 {
            return words.prefix(2).compactMap {
                $0.first.map { String($0) }
            }.joined().uppercased()
        }
        return String(value.prefix(1)).uppercased()
    }

    private var placeholderColors: [Color] {
        if group {
            return [Color(hex: 0x5BBE69), Color(hex: 0x238B52)]
        }
        let palettes: [[Color]] = [
            [Color(hex: 0x6787B8), Color(hex: 0x3D5C8C)],
            [Color(hex: 0x8A78B8), Color(hex: 0x5E4B91)],
            [Color(hex: 0x4D9D9B), Color(hex: 0x287470)],
            [Color(hex: 0xC98A56), Color(hex: 0x9A5B31)],
            [Color(hex: 0xB96F83), Color(hex: 0x88445A)],
            [Color(hex: 0x777F91), Color(hex: 0x4D5668)]
        ]
        let seed = fallbackName.unicodeScalars.reduce(0) {
            ($0 &+ Int($1.value)) & 0x7fffffff
        }
        return palettes[seed % palettes.count]
    }

    private var placeholder: some View {
        ZStack {
            LinearGradient(
                colors: placeholderColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            if group {
                Image(systemName: "person.3.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size * 0.50, height: size * 0.50)
                    .foregroundStyle(.white.opacity(0.94))
            } else if !monogram.isEmpty {
                Text(monogram)
                    .font(.system(
                        size: size * (monogram.count > 1 ? 0.34 : 0.42),
                        weight: .semibold,
                        design: .rounded
                    ))
                    .foregroundStyle(.white.opacity(0.96))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            } else {
                Image(systemName: "person.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size * 0.46, height: size * 0.46)
                    .foregroundStyle(.white.opacity(0.94))
            }
        }
    }

    private func loadFromLocalStore() async {
        guard image == nil else { return }
        let stable = ImageCacheKey.stablePath(path)
        guard !stable.isEmpty else { return }
        let loaded: UIImage? = await Task.detached(
            priority: .userInitiated
        ) { () -> UIImage? in
            if let memory = ImageStore.shared.get(stable)
                ?? ImageStore.shared.get(ImageCacheKey.avatar(stable))
                ?? ImageStore.shared.getBestAvailable(stable) {
                return memory
            }
            guard let data = ImageStore.shared.diskRead(stable)
                    ?? LocalStore.read(stable) else { return nil }
            return RemoteImage.downsampled(data, maxSide: 150)
                ?? UIImage(data: data)
        }.value
        guard !Task.isCancelled, let loaded else { return }
        image = loaded
        ImageStore.shared.putAvatar(stable, loaded)
    }
}

private struct InAppGroupNotificationPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .xPressFeedback(
                configuration.isPressed,
                scale: 0.985,
                opacity: 0.92
            )
    }
}

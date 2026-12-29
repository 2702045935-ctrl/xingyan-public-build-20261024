import SwiftUI

enum GroupInviteVisual {
    static var accent: Color { OrbitTheme.jade }
    static var accentDeep: Color { OrbitTheme.jadeDeep }
    static var pageFill: Color { C.pageBg }
    static var accentSoft: Color { OrbitTheme.jadeSoft }
}

struct GroupInviteSurface<Content: View>: View {
    var padding: CGFloat = 0
    var cornerRadius: CGFloat = 18
    let content: Content

    init(
        padding: CGFloat = 0,
        cornerRadius: CGFloat = 18,
        @ViewBuilder content: () -> Content
    ) {
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(
                    cornerRadius: cornerRadius,
                    style: .continuous
                )
                .fill(C.cardBg)
            }
            .clipShape(
                RoundedRectangle(
                    cornerRadius: cornerRadius,
                    style: .continuous
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: cornerRadius,
                    style: .continuous
                )
                .stroke(C.hairline.opacity(0.88), lineWidth: 0.6)
            }
    }
}

struct GroupInviteRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                Color.primary
                    .opacity(configuration.isPressed ? 0.045 : 0)
                    .allowsHitTesting(false)
            }
    }
}

struct GroupInviteCardInfo: Identifiable, Hashable {
    var groupId: String
    var groupName: String
    var avatar: String
    var memberIds: [String]
    var memberCount: Int
    var inviterId: String
    var inviterName: String
    var code: String
    var inviteURL: String

    var id: String { groupId + ":" + resolvedCode }

    init(groupId: String,
         groupName: String,
         avatar: String = "",
         memberIds: [String] = [],
         memberCount: Int = 0,
         inviterId: String = "",
         inviterName: String = "",
         code: String,
         inviteURL: String = "") {
        self.groupId = groupId
        self.groupName = groupName
        self.avatar = avatar
        self.memberIds = memberIds
        self.memberCount = memberCount
        self.inviterId = inviterId
        self.inviterName = inviterName
        self.code = code
        self.inviteURL = inviteURL
    }

    init?(json: String) {
        guard let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any],
              (object["cardType"] as? String) == "group_invite" else {
            return nil
        }
        let groupId = (object["groupId"] as? String)
            ?? (object["chatId"] as? String)
            ?? ""
        let groupName = (object["name"] as? String)
            ?? (object["groupName"] as? String)
            ?? ""
        guard !groupId.isEmpty, !groupName.isEmpty else { return nil }
        self.groupId = groupId
        self.groupName = groupName
        self.avatar = (object["avatar"] as? String) ?? ""
        self.memberIds = (object["memberIds"] as? [String]) ?? []
        self.memberCount = (object["memberCount"] as? NSNumber)?.intValue ?? 0
        self.inviterId = (object["inviterId"] as? String) ?? ""
        self.inviterName = (object["inviterName"] as? String) ?? ""
        self.code = (object["code"] as? String) ?? ""
        self.inviteURL = (object["url"] as? String) ?? ""
        guard !resolvedCode.isEmpty else { return nil }
    }

    var displayAvatar: String {
        let clean = avatar.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !clean.contains("/uploads/group-") else {
            return ""
        }
        return clean
    }

    var resolvedCode: String {
        let direct = code.trimmingCharacters(in: .whitespacesAndNewlines)
        if !direct.isEmpty { return direct }
        let raw = inviteURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: raw),
              let value = components.queryItems?
                .first(where: { $0.name == "c" || $0.name == "code" })?
                .value else {
            return ""
        }
        return value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var memberLine: String {
        guard memberCount > 0 else { return "" }
        return "\(memberCount) " + Tr("位成员")
    }

    var inviterLine: String {
        let inviter = inviterName.trimmingCharacters(in: .whitespacesAndNewlines)
        return inviter.isEmpty
            ? Tr("邀请你加入群聊")
            : inviter + " " + Tr("邀请你加入群聊")
    }

    var jsonString: String {
        let object: [String: Any] = [
            "cardType": "group_invite",
            "groupId": groupId,
            "name": groupName,
            "avatar": avatar,
            "memberIds": Array(memberIds.prefix(GroupMosaicGeometry.previewMemberLimit)),
            "memberCount": max(0, memberCount),
            "inviterId": inviterId,
            "inviterName": inviterName,
            "code": resolvedCode,
            "url": inviteURL
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: object),
              let value = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return value
    }
}

struct GroupInviteAvatar: View {
    let info: GroupInviteCardInfo
    var size: CGFloat = 58
    var radius: CGFloat = 16

    var body: some View {
        if !info.displayAvatar.isEmpty {
            Avatar(
                path: info.displayAvatar,
                size: size,
                radius: radius,
                circle: false,
                group: true
            )
        } else {
            GroupAvatarMosaic(
                chatId: info.groupId,
                memberIds: info.memberIds,
                size: size,
                radius: radius,
                sphereIntensity: 0
            )
        }
    }
}

struct GroupInviteIdentityAvatar: View {
    let info: GroupInviteCardInfo
    var size: CGFloat = 52
    var inviterSize: CGFloat = 20
    var radius: CGFloat = 14

    @EnvironmentObject private var app: AppState

    private var memberIds: [String] {
        if !info.memberIds.isEmpty { return info.memberIds }
        return app.chats.first(where: { $0.id == info.groupId })?.memberIds ?? []
    }

    private var inviterAvatarPath: String {
        guard !info.inviterId.isEmpty else { return "" }
        return app.contact(for: info.inviterId)?.avatarPath ?? ""
    }

    private var showsInviterBadge: Bool {
        !info.inviterId.isEmpty
            || !info.inviterName.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty
    }

    var body: some View {
        Group {
            if !info.displayAvatar.isEmpty {
                Avatar(
                    path: info.displayAvatar,
                    size: size,
                    radius: size / 2,
                    circle: true,
                    group: true,
                    fallbackName: info.groupName
                )
            } else {
                GroupAvatarMosaic(
                    chatId: info.groupId,
                    memberIds: memberIds,
                    size: size,
                    radius: radius
                )
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if showsInviterBadge {
                Avatar(
                    path: inviterAvatarPath,
                    size: inviterSize,
                    radius: inviterSize / 2,
                    circle: true,
                    fallbackName: info.inviterName
                )
                .padding(2)
                .background(ChatMessageSurface.cardFill, in: Circle())
                .offset(x: 3, y: 3)
                .accessibilityHidden(true)
            }
        }
    }
}

struct GroupInviteGroupIdentityCard: View {
    let info: GroupInviteCardInfo
    var eyebrow: String = Tr("群聊邀请")
    var detail: String = ""
    var statusText: String = ""
    var avatarSize: CGFloat = 64

    private var memberLine: String {
        info.memberLine.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var resolvedDetail: String {
        detail.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var resolvedStatus: String {
        statusText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        GroupInviteSurface(cornerRadius: 20) {
            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 14) {
                    GroupInviteIdentityAvatar(
                        info: info,
                        size: avatarSize,
                        inviterSize: max(20, avatarSize * 0.31),
                        radius: avatarSize / 2
                    )

                    VStack(alignment: .leading, spacing: 4) {
                        if !eyebrow.isEmpty {
                            Text(eyebrow)
                                .font(pf(11.5, .semibold))
                                .foregroundStyle(GroupInviteVisual.accentDeep)
                                .lineLimit(1)
                        }

                        Text(info.groupName)
                            .font(pf(18.5, .semibold))
                            .foregroundColor(C.label)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)

                        if !memberLine.isEmpty {
                            HStack(spacing: 5) {
                                Image(systemName: "person.2.fill")
                                    .font(.system(size: 10.5, weight: .semibold))
                                Text(memberLine)
                                    .font(pf(13))
                                    .lineLimit(1)
                            }
                            .foregroundColor(C.subLabel)
                        }

                        if !resolvedDetail.isEmpty {
                            Text(resolvedDetail)
                                .font(pf(12.5, .medium))
                                .foregroundColor(GroupInviteVisual.accentDeep)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(16)

                if !resolvedStatus.isEmpty {
                    Rectangle()
                        .fill(C.hairline.opacity(0.72))
                        .frame(height: 0.5)

                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(GroupInviteVisual.accent)
                        Text(resolvedStatus)
                            .font(pf(12.5, .medium))
                            .foregroundColor(C.subLabel)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.primary.opacity(0.018))
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct GroupInviteCardBubble: View {
    let info: GroupInviteCardInfo

    var body: some View {
        WeChatMessageCard(width: ChatMessageSurface.cardWidth, padding: 0) {
            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 12) {
                    GroupInviteIdentityAvatar(
                        info: info,
                        size: 52,
                        inviterSize: 20,
                        radius: 14
                    )
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(spacing: 4) {
                            Image(systemName: "person.2.fill")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text(Tr("群聊邀请"))
                                .font(pf(9.5, .semibold))
                                .tracking(0.55)
                        }
                        .foregroundStyle(GroupInviteVisual.accentDeep)

                        Text(info.groupName)
                            .font(pf(15.5, .semibold))
                            .foregroundColor(C.label)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(cardDetail)
                            .font(pf(12, .regular))
                            .foregroundColor(C.subLabel)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 74)

                Rectangle()
                    .fill(ChatMessageSurface.cardBorder.opacity(0.72))
                    .frame(height: 0.5)

                HStack(spacing: 6) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(GroupInviteVisual.accent)
                    Text(footerMemberLine)
                        .font(pf(11.5, .medium))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    Text(Tr("加入群聊"))
                        .font(pf(11, .semibold))
                        .foregroundColor(GroupInviteVisual.accentDeep)
                        .padding(.horizontal, 10)
                        .frame(height: 22)
                        .background(
                            GroupInviteVisual.accentSoft.opacity(0.62),
                            in: Capsule(style: .continuous)
                        )
                }
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(Color.primary.opacity(0.025))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            [
                info.groupName,
                info.inviterLine,
                info.memberLine,
                Tr("加入群聊")
            ]
                .filter { !$0.isEmpty }
                .joined(separator: "，")
        )
    }

    private var footerMemberLine: String {
        let members = info.memberLine.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return members.isEmpty ? Tr("群聊邀请") : members
    }

    private var cardDetail: String {
        let inviter = info.inviterLine.trimmingCharacters(in: .whitespacesAndNewlines)
        return inviter
    }
}

struct GroupInviteLandingView: View {
    let info: GroupInviteCardInfo
    var onJoined: (Chat) -> Void

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var phase: Phase = .idle
    @State private var joinedChat: Chat?
    @State private var errorText = ""

    private enum Phase {
        case idle
        case joining
        case joined
        case failed
    }

    private var canSubmit: Bool {
        phase != .joining && !info.resolvedCode.isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("群聊邀请"), back: { dismiss() }) {
                EmptyView()
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    GroupInviteGroupIdentityCard(
                        info: info,
                        eyebrow: Tr("群聊邀请"),
                        detail: info.inviterLine,
                        statusText: phase == .joined
                            ? Tr("你已在这个群里，可以直接进入群聊")
                            : "",
                        avatarSize: 68
                    )

                    invitationNoteCard

                    if phase == .failed && !errorText.isEmpty {
                        errorCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 22)
            }
        }
        .background(GroupInviteVisual.pageFill.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            GroupInvitePrimaryButton(
                title: actionTitle,
                symbol: phase == .joined
                    ? "arrow.right.circle.fill"
                    : "person.badge.plus",
                busy: phase == .joining,
                enabled: canSubmit
            ) {
                submit()
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, max(8, L.safeBottom * 0.34))
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Rectangle()),
                    showsEdge: false
                )
                .ignoresSafeArea(edges: .bottom)
            }
        }
        .onAppear {
            if info.resolvedCode.isEmpty {
                phase = .failed
                errorText = Tr("这张群邀请卡已经失效，请让朋友重新发送")
            }
        }
    }

    private var actionTitle: String {
        switch phase {
        case .joining: return Tr("正在加入…")
        case .joined: return joinedChat == nil ? Tr("完成") : Tr("进入群聊")
        case .failed: return Tr("重新加入")
        case .idle: return Tr("加入群聊")
        }
    }

    private var invitationNoteCard: some View {
        GroupInviteSurface(padding: 14, cornerRadius: 18) {
            HStack(alignment: .top, spacing: 11) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(GroupInviteVisual.accent)
                    .frame(width: 30, height: 30)
                    .background(
                        GroupInviteVisual.accentSoft,
                        in: RoundedRectangle(cornerRadius: 9,
                                              style: .continuous)
                    )
                VStack(alignment: .leading, spacing: 4) {
                    Text(Tr("加入前确认"))
                        .font(pf(14.5, .semibold))
                        .foregroundColor(C.label)
                    Text(Tr("确认群名称和邀请人无误后加入。进群后可在群聊信息中查看成员并退出。"))
                        .font(pf(12.5))
                        .foregroundColor(C.subLabel)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var errorCard: some View {
        GroupInviteSurface(padding: 13, cornerRadius: 16) {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(Color(hex: 0xE34F4A))
                Text(errorText)
                    .font(pf(12.5, .medium))
                    .foregroundColor(C.label)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
        }
    }

    private func submit() {
        if phase == .joined {
            if let joinedChat {
                onJoined(joinedChat)
            } else {
                dismiss()
            }
            return
        }
        let invitationCode = info.resolvedCode
        guard !invitationCode.isEmpty, phase != .joining else { return }
        phase = .joining
        errorText = ""
        SystemHaptics.light()
        Task { @MainActor in
            let result = await API.shared.joinByInvite(code: invitationCode)
            if let error = result.error {
                phase = .failed
                errorText = error
                SystemHaptics.error()
                return
            }
            await app.loadChats()
            let target = result.chat
                ?? app.chats.first(where: { $0.id == info.groupId })
            guard let target else {
                phase = .failed
                errorText = Tr("已经加入群聊，但暂时没有找到这个群，请返回会话列表刷新")
                return
            }
            joinedChat = target
            phase = .joined
            SystemHaptics.success()
            app.show(Tr("已加入群聊"))
            onJoined(target)
        }
    }
}

struct GroupInviteHero: View {
    let kicker: String
    let title: String
    let subtitle: String
    let symbol: String
    var badge: String = ""

    var body: some View {
        GroupInviteSurface(padding: 14, cornerRadius: 20) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(GroupInviteVisual.accentSoft)
                    Image(systemName: symbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(GroupInviteVisual.accent)
                }
                .frame(width: 50, height: 50)
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(
                            GroupInviteVisual.accent.opacity(0.10),
                            lineWidth: 0.6
                        )
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(kicker)
                        .font(pf(10.5, .semibold))
                        .tracking(0.8)
                        .foregroundStyle(C.subLabel)
                    Text(title)
                        .font(pf(18.5, .semibold))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(pf(12.5, .medium))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if !badge.isEmpty {
                    Text(badge)
                        .font(pf(10.5, .semibold))
                        .foregroundStyle(GroupInviteVisual.accentDeep)
                        .padding(.horizontal, 9)
                        .frame(height: 25)
                        .background(
                            GroupInviteVisual.accentSoft,
                            in: Capsule(style: .continuous)
                        )
                }
            }
        }
    }
}

struct GroupInvitePrimaryButton: View {
    let title: String
    var symbol: String = "paperplane.fill"
    var busy = false
    var enabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if busy {
                    ProgressView()
                        .tint(enabled ? .white : C.subLabel)
                        .scaleEffect(0.72)
                } else {
                    Image(systemName: symbol)
                        .font(.system(size: 12.5, weight: .semibold))
                }
                Text(title)
                    .font(pf(16, .semibold))
            }
            .foregroundStyle(enabled ? Color.white : C.subLabel)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                enabled ? GroupInviteVisual.accent : C.controlSurface,
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(
                        enabled
                            ? Color.white.opacity(0.14)
                            : C.hairline.opacity(0.75),
                        lineWidth: 0.6
                    )
            }
        }
        .buttonStyle(.plain)
        .disabled(!enabled || busy)
    }
}

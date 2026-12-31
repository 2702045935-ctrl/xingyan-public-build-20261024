import SwiftUI

struct ContactCardWechat: View {
    let userId: String
    let name: String
    let wxId: String
    let bio: String
    let initialLikedByMe: Bool
    let initialProfileLikeCount: Int
    let region: String
    let avatarPath: String
    let isEyes: Bool

    let remarkLine: String
    let permLine: String
    let moreLine: String

    let momentsHint: String
    let thumbs: [String]
    let isBot: Bool

    let relation: String
    let networkProvince: String
    let deviceModel: String

    let onClose: () -> Void
    let onAvatar: () -> Void
    let onMessage: () -> Void
    let onVoice: () -> Void
    let onVideo: () -> Void
    let onAICall: () -> Void
    let onMoments: () -> Void
    let onRemark: () -> Void
    let onPerm: () -> Void
    let onMore: () -> Void
    let onMenu: () -> Void
    let onApply: () -> Void
    let onAgree: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var app: AppState

    @State private var askCall = false
    @State private var appeared = false

    @State private var social: API.FeedSocialStats?
    @State private var socialLoaded = false
    @State private var likedByMe = false
    @State private var profileLikeCount = 0
    @State private var followingUser = false
    @State private var socialActionBusy = false

    private var pageBg: Color {
        scheme == .dark
            ? Color(hex: 0x000000)
            : Color(uiColor: .systemGroupedBackground)
    }
    private var cardBg: Color {
        scheme == .dark
            ? Color(hex: 0x1C1C1E)
            : Color(uiColor: .systemBackground)
    }
    private var ink: Color { C.label }
    private var gray: Color { C.subLabel }
    private var hair: Color { C.hairline }
    private var avatarSize: CGFloat { 114 }
    private var cardRadius: CGFloat { XDesign.Radius.sheet }

    private var isSelf: Bool { relation == "self" }

    private var isEyesBot: Bool { isEyes }

    var body: some View {
        VStack(spacing: 0) {
            nav
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    quickActions
                    detailsSection
                    socialSection
                    if !isSelf && !isBot && relation == "friend" {
                        managementSection
                    }
                    momentsSection
                    buttons
                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, max(20, L.safeBottom + 12))
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 6)
            }
            .scrollIndicators(.hidden)
        }
        .background(contactBackdrop)
        .onAppear {
            guard !appeared else { return }
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(.easeOut(duration: XDesign.Motion.page)) {
                    appeared = true
                }
            }
        }
        .task(id: userId) {
            guard !isBot, !userId.isEmpty else { return }
            let result = try? await API.shared.feedSocial(userId: userId)
            social = result
            likedByMe = result?.liked ?? initialLikedByMe
            profileLikeCount = result?.profileLikes
                ?? initialProfileLikeCount
            followingUser = result?.isFollowing ?? false
            socialLoaded = true
        }
        .confirmationDialog(
            Tr("音视频通话"),
            isPresented: $askCall,
            titleVisibility: .visible
        ) {
            Button(Tr("语音通话")) { onVoice() }
            Button(Tr("视频通话")) { onVideo() }
            Button(Tr("取消"), role: .cancel) { }
        }
    }

    private var contactBackdrop: some View {
        ZStack {
            pageBg
            if !isEyesBot, !avatarPath.isEmpty {
                Avatar(
                    path: avatarPath,
                    size: 360,
                    radius: 180,
                    circle: true,
                    fallbackName: name
                )
                .frame(width: 360, height: 360)
                .blur(radius: 56)
                .saturation(scheme == .dark ? 1.18 : 0.92)
                .brightness(scheme == .dark ? -0.04 : 0.03)
                .opacity(scheme == .dark ? 0.24 : 0.14)
                .offset(y: -L.safeTop - 142)
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: .top
                )
                .allowsHitTesting(false)
            }
            LinearGradient(
                colors: scheme == .dark
                    ? [
                        Color(hex: 0x1C1C1E),
                        Color.black.opacity(0.0)
                    ]
                    : [
                        Color.white.opacity(0.90),
                        Color(uiColor: .systemGroupedBackground)
                            .opacity(0.0)
                    ],
                startPoint: .top,
                endPoint: .center
            )
        }
        .ignoresSafeArea()
    }

    private var cardSurface: some View {
        RoundedRectangle(cornerRadius: cardRadius, style: .continuous)
            .fill(cardBg)
    }

    private var relationLabel: String {
        switch relation {
        case "self": return Tr("我的名片")
        case "friend": return Tr("星言联系人")
        case "incoming": return Tr("朋友验证")
        case "requested": return Tr("等待验证")
        default: return Tr("待建立联系")
        }
    }

    private var cleanUsername: String {
        let trimmed = wxId.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["微信号：", "微信号:", "星言号：", "星言号:"] {
            if trimmed.hasPrefix(prefix) {
                return String(trimmed.dropFirst(prefix.count))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return trimmed.isEmpty ? "—" : trimmed
    }

    private var signatureText: String {
        bio.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var regionValue: String {
        let value = region.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? Tr("未知") : value
    }

    private var networkValue: String {
        let value = networkProvince.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return value.isEmpty ? Tr("未知") : value
    }

    private var deviceValue: String {
        let value = deviceModel.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return value.isEmpty ? Tr("未知") : value
    }

    private var nav: some View {
        NavBar(
            title: Tr(isSelf ? "个人名片" : "星言身份"),
            back: { onClose() }
        ) {
            Button {
                SystemHaptics.selection()
                onMenu()
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ink)
                    .frame(width: 40, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("更多"))
        }
        .background(Color.clear)
    }

    private var header: some View {
        VStack(spacing: 0) {
            Button {
                SystemHaptics.light()
                onAvatar()
            } label: {
                ZStack {
                    if scheme == .dark {
                        Ellipse()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.clear,
                                        Color(hex: 0xD8F0FF)
                                            .opacity(0.22),
                                        Color(uiColor: .systemBlue)
                                            .opacity(0.26),
                                        Color.clear
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: 128, height: 24)
                            .blur(radius: 18)
                            .offset(y: 66)
                            .blendMode(.screen)
                            .allowsHitTesting(false)
                    }

                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true,
                        clear: true,
                        tint: scheme == .dark
                            ? Color.black.opacity(0.18)
                            : Color.white.opacity(0.10),
                        veilStrength: 0.16
                    )
                    .frame(width: 154, height: 154)
                    .overlay {
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(
                                            scheme == .dark ? 0.30 : 0.84
                                        ),
                                        Color.white.opacity(
                                            scheme == .dark ? 0.06 : 0.22
                                        )
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.9
                            )
                    }
                    .shadow(
                        color: Color.black.opacity(
                            scheme == .dark ? 0.32 : 0.12
                        ),
                        radius: 18,
                        y: 8
                    )
                    .shadow(
                        color: scheme == .dark
                            ? Color(uiColor: .systemBlue)
                                .opacity(0.22)
                            : Color.clear,
                        radius: 22,
                        y: 14
                    )

                    Circle()
                        .strokeBorder(
                            Color.white.opacity(
                                scheme == .dark ? 0.14 : 0.44
                            ),
                            lineWidth: 0.7
                        )
                        .frame(width: 136, height: 136)

                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(
                                        scheme == .dark ? 0.22 : 0.58
                                    ),
                                    Color.clear
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 62, height: 9)
                        .blur(radius: 1.8)
                        .offset(y: -57)
                        .blendMode(.screen)
                        .allowsHitTesting(false)

                    Group {
                        if isEyesBot {
                            JarvisEyesAvatar(size: avatarSize)
                                .frame(
                                    width: avatarSize,
                                    height: avatarSize
                                )
                        } else {
                            Avatar(
                                path: avatarPath,
                                size: avatarSize,
                                radius: avatarSize / 2,
                                circle: true,
                                fallbackName: name
                            )
                        }
                    }
                    .messageContactPortraitFrame(avatarSize)
                    .contentShape(Circle())
                }
            }
            .buttonStyle(XDesignPressStyle(scale: 0.96))
            .accessibilityLabel(Tr("查看头像"))
            .padding(.bottom, 13)

            HStack(spacing: 4) {
                Image(systemName: isBot ? "sparkles" : "person.fill")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color(uiColor: .systemBlue))
                Text(isBot ? Tr("星言助手") : relationLabel)
                    .font(systemTextFont(
                        13,
                        .semibold,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(ink.opacity(0.86))
            }
            .padding(.horizontal, 12)
            .frame(height: 28)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        Capsule(style: .continuous)
                    ),
                    interactive: false,
                    showsEdge: true,
                    clear: true,
                    tint: scheme == .dark
                        ? Color.white.opacity(0.035)
                        : Color.black.opacity(0.025),
                    veilStrength: 0.10
                )
            }
            .padding(.bottom, 9)

            Text(name.isEmpty ? Tr("星言用户") : name)
                .nicknameStyle(.identity)
                .font(systemTextFont(
                    31,
                    .semibold,
                    relativeTo: .largeTitle
                ))
                .tracking(-0.45)
                .foregroundStyle(ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.72)

            HStack(spacing: 5) {
                Image(systemName: "at")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color(uiColor: .systemBlue))
                Text(Tr("星言号"))
                    .foregroundStyle(gray)
                Text(cleanUsername)
                    .foregroundStyle(ink.opacity(0.82))
                    .copyOnLongPress(cleanUsername) { app.show($0) }
            }
            .font(systemTextFont(
                13.5,
                .medium,
                relativeTo: .subheadline
            ))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .padding(.horizontal, 11)
            .frame(height: 32)
            .background {
                NativeUltraThinFrostedSurface(
                    shape: AnyShape(
                        Capsule(style: .continuous)
                    ),
                    showsEdge: true
                )
            }
            .padding(.top, 8)

            if !signatureText.isEmpty {
                Text(signatureText)
                    .font(systemTextFont(
                        15,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(ink.opacity(0.78))
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)
                    .padding(.horizontal, 6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
    }

    @ViewBuilder
    private var quickActions: some View {
        HStack(alignment: .top, spacing: 8) {
            if isSelf {
                quickAction(
                    title: Tr("朋友圈"),
                    symbol: "photo.on.rectangle",
                    tint: Color(uiColor: .systemBlue)
                ) {
                    onMoments()
                }
                quickAction(
                    title: Tr("头像"),
                    symbol: "person.crop.circle",
                    tint: Color(uiColor: .systemTeal)
                ) {
                    onAvatar()
                }
                quickAction(
                    title: Tr("资料"),
                    symbol: "person.text.rectangle",
                    tint: Color(uiColor: .systemIndigo)
                ) {
                    onMore()
                }
                quickAction(
                    title: Tr("更多"),
                    symbol: "ellipsis",
                    tint: gray
                ) {
                    onMenu()
                }
            } else if isBot {
                quickAction(
                    title: Tr("发消息"),
                    symbol: "message.fill",
                    tint: Color(uiColor: .systemBlue)
                ) {
                    onMessage()
                }
                quickAction(
                    title: Tr("语音通话"),
                    symbol: "waveform",
                    tint: Color(uiColor: .systemGreen)
                ) {
                    onAICall()
                }
                quickAction(
                    title: Tr("更多"),
                    symbol: "ellipsis",
                    tint: gray
                ) {
                    onMenu()
                }
            } else {
                quickAction(
                    title: Tr("发消息"),
                    symbol: "message.fill",
                    tint: Color(uiColor: .systemBlue)
                ) {
                    onMessage()
                }
                quickAction(
                    title: Tr("语音"),
                    symbol: "phone.fill",
                    tint: Color(uiColor: .systemGreen),
                    enabled: relation == "friend"
                ) {
                    onVoice()
                }
                quickAction(
                    title: Tr("视频"),
                    symbol: "video.fill",
                    tint: Color(uiColor: .systemIndigo),
                    enabled: relation == "friend"
                ) {
                    onVideo()
                }
                quickAction(
                    title: Tr("更多"),
                    symbol: "ellipsis",
                    tint: gray
                ) {
                    onMenu()
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func quickAction(
        title: String,
        symbol: String,
        tint: Color,
        enabled: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            SystemHaptics.light()
            action()
        } label: {
            VStack(spacing: 7) {
                ZStack {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true,
                        clear: true,
                        tint: enabled
                            ? tint.opacity(
                                scheme == .dark ? 0.20 : 0.14
                            )
                            : C.searchBg,
                        veilStrength: 0.14
                    )
                    Image(systemName: symbol)
                        .font(.system(
                            size: 20,
                            weight: .semibold
                        ))
                        .foregroundStyle(
                            enabled
                                ? tint
                                : gray.opacity(0.58)
                        )
                        .symbolRenderingMode(.hierarchical)
                }
                .frame(width: 58, height: 58)
                .shadow(
                    color: Color.black.opacity(
                        scheme == .dark ? 0.22 : 0.08
                    ),
                    radius: 10,
                    y: 5
                )

                Text(title)
                    .font(systemTextFont(
                        11.5,
                        .medium,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(enabled ? ink : gray.opacity(0.72))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.94))
        .disabled(!enabled)
        .accessibilityLabel(title)
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle(Tr("星言资料"))
            sectionCard {
                infoRow(
                    symbol: "at",
                    tint: Color(uiColor: .systemBlue),
                    title: Tr("星言号"),
                    value: cleanUsername
                )
                .copyOnLongPress(cleanUsername) { app.show($0) }

                rowDivider

                infoRow(
                    symbol: "location",
                    tint: Color(uiColor: .systemGreen),
                    title: Tr("地区"),
                    value: regionValue
                )

                rowDivider

                infoRow(
                    symbol: "network",
                    tint: Color(uiColor: .systemBlue),
                    title: Tr("网络属地"),
                    value: networkValue
                )

                rowDivider

                infoRow(
                    symbol: "iphone",
                    tint: Color(uiColor: .systemPurple),
                    title: Tr("手机型号"),
                    value: deviceValue
                )
            }
        }
    }

    private var socialSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle(Tr("社交"))
            sectionCard {
                HStack(spacing: 0) {
                    socialMetric(
                        socialLoaded ? (social?.following ?? 0) : nil,
                        title: Tr("关注")
                    )
                    metricDivider
                    socialMetric(
                        socialLoaded ? (social?.followers ?? 0) : nil,
                        title: Tr("粉丝")
                    )
                    metricDivider
                    socialMetric(
                        socialLoaded
                            ? (social?.likes ?? profileLikeCount)
                            : nil,
                        title: Tr("获赞")
                    )
                }
                .padding(.vertical, 14)

                if !isSelf && !isBot {
                    rowDivider
                    HStack(spacing: 10) {
                        identitySocialButton(
                            title: likedByMe
                                ? (
                                    profileLikeCount > 0
                                        ? shortMetric(profileLikeCount)
                                        : Tr("已点赞")
                                )
                                : Tr("点赞"),
                            symbol: likedByMe ? "heart.fill" : "heart",
                            active: likedByMe,
                            activeTint: Color(hex: 0xFF4868)
                        ) {
                            toggleProfileLike()
                        }
                        identitySocialButton(
                            title: followingUser ? Tr("已关注") : Tr("关注"),
                            symbol: followingUser
                                ? "checkmark"
                                : "person.badge.plus",
                            active: followingUser,
                            activeTint: CheckmarkVisual.blue
                        ) {
                            toggleProfileFollow()
                        }
                    }
                    .disabled(socialActionBusy)
                    .padding(14)
                }
            }
        }
    }

    private var managementSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle(Tr("联系人"))
            sectionCard {
                actionableRow(
                    symbol: "tag.fill",
                    tint: Color(uiColor: .systemBlue),
                    title: Tr("设置备注和标签"),
                    value: remarkLine
                ) {
                    onRemark()
                }

                rowDivider

                actionableRow(
                    symbol: "lock.shield.fill",
                    tint: Color(uiColor: .systemIndigo),
                    title: Tr("朋友权限"),
                    value: permLine
                ) {
                    onPerm()
                }

                rowDivider

                actionableRow(
                    symbol: "person.text.rectangle",
                    tint: Color(uiColor: .systemGray),
                    title: Tr("更多资料"),
                    value: moreLine
                ) {
                    onMore()
                }
            }
        }
    }

    private var momentsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle(Tr("朋友圈"))
            momentsRow
        }
    }

    private var momentsRow: some View {
        Button {
            SystemHaptics.selection()
            onMoments()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    iconTile(
                        symbol: "photo.on.rectangle",
                        tint: Color(uiColor: .systemBlue)
                    )

                    VStack(alignment: .leading, spacing: 3) {
                        Text(Tr("朋友圈"))
                            .font(systemTextFont(
                                16,
                                .medium,
                                relativeTo: .body
                            ))
                            .foregroundStyle(ink)
                        if !momentsHint.isEmpty {
                            Text(Tr(momentsHint))
                                .font(systemTextFont(
                                    12.5,
                                    .regular,
                                    relativeTo: .footnote
                                ))
                                .foregroundStyle(gray)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 8)
                    Chevron(size: 9, line: 1.7)
                }

                if !thumbs.isEmpty {
                    HStack(spacing: 3) {
                        ForEach(thumbs.prefix(3).indices, id: \.self) { index in
                            RemoteImage(path: thumbs[index])
                                .frame(maxWidth: .infinity)
                                .frame(height: 78)
                                .clipped()
                        }
                    }
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                    )
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                        .stroke(
                            hair.opacity(0.72),
                            lineWidth: 0.6
                        )
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.985))
    }

    @ViewBuilder
    private var buttons: some View {
        if !isSelf {
            HStack(spacing: 10) {
                Button {
                    SystemHaptics.light()
                    onMessage()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "bubble.left.fill")
                            .font(.system(size: 14, weight: .semibold))
                        Text(Tr("发消息"))
                            .font(systemTextFont(
                                16,
                                .semibold,
                                relativeTo: .headline
                            ))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        LinearGradient(
                            colors: [
                                Color(uiColor: .systemBlue),
                                Color(hex: 0x0066E8)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Capsule()
                    )
                    .overlay {
                        Capsule()
                            .strokeBorder(
                                Color.white.opacity(0.24),
                                lineWidth: 0.8
                            )
                    }
                    .overlay(alignment: .top) {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.24),
                                        Color.clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: 12)
                            .padding(.horizontal, 34)
                            .offset(y: 3)
                            .blur(radius: 1.5)
                            .allowsHitTesting(false)
                    }
                    .shadow(
                        color: Color(uiColor: .systemBlue).opacity(0.26),
                        radius: 10,
                        y: 4
                    )
                }
                .buttonStyle(XDesignPressStyle(scale: 0.98))

                Button {
                    SystemHaptics.light()
                    secondTap()
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: secondIcon)
                            .font(.system(size: 14, weight: .semibold))
                        Text(secondTitle)
                            .font(systemTextFont(
                                15,
                                .semibold,
                                relativeTo: .subheadline
                            ))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .foregroundStyle(secondEnabled ? ink : gray)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background(
                        C.searchBg,
                        in: Capsule()
                    )
                    .overlay {
                        Capsule()
                        .stroke(
                            hair.opacity(0.8),
                            lineWidth: 0.7
                        )
                    }
                }
                .buttonStyle(XDesignPressStyle(scale: 0.98))
                .disabled(!secondEnabled)
            }
            .padding(.top, 2)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(systemTextFont(
                12.5,
                .semibold,
                relativeTo: .footnote
            ))
            .tracking(0.18)
            .foregroundStyle(gray.opacity(0.94))
            .padding(.leading, 6)
    }

    private func sectionCard<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(cardSurface)
        .overlay {
            RoundedRectangle(
                cornerRadius: cardRadius,
                style: .continuous
            )
            .stroke(
                hair.opacity(0.72),
                lineWidth: XDesign.Stroke.hairline
            )
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.14 : 0.045),
            radius: 9,
            y: 3
        )
    }

    private func iconTile(symbol: String, tint: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            tint.opacity(scheme == .dark ? 0.24 : 0.16),
                            tint.opacity(scheme == .dark ? 0.14 : 0.09)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Image(systemName: symbol)
                .font(.system(size: 14.5, weight: .semibold))
                .foregroundStyle(tint)
        }
        .frame(width: 32, height: 32)
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(tint.opacity(0.12), lineWidth: 0.5)
        }
    }

    private func infoRow(
        symbol: String,
        tint: Color,
        title: String,
        value: String
    ) -> some View {
        HStack(spacing: 12) {
            iconTile(symbol: symbol, tint: tint)
            Text(title)
                .font(systemTextFont(
                    16,
                    .medium,
                    relativeTo: .body
                ))
                .foregroundStyle(ink)
                .layoutPriority(1)
            Spacer(minLength: 10)
            Text(value)
                .font(systemTextFont(
                    15.5,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundStyle(gray)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }

    private func actionableRow(
        symbol: String,
        tint: Color,
        title: String,
        value: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            SystemHaptics.selection()
            action()
        } label: {
            HStack(spacing: 12) {
                iconTile(symbol: symbol, tint: tint)
                Text(title)
                    .font(systemTextFont(
                        16,
                        .medium,
                        relativeTo: .body
                    ))
                    .foregroundStyle(ink)
                    .layoutPriority(1)
                Spacer(minLength: 10)
                if !value.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty {
                    Text(value)
                        .font(systemTextFont(
                            14,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(gray)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                }
                Chevron(size: 8, line: 1.7)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.985))
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(hair.opacity(0.72))
            .frame(height: XDesign.Stroke.hairline)
            .padding(.leading, 60)
    }

    private var metricDivider: some View {
        Rectangle()
            .fill(hair.opacity(0.72))
            .frame(width: XDesign.Stroke.hairline, height: 32)
    }

    private func socialMetric(
        _ value: Int?,
        title: String
    ) -> some View {
        VStack(spacing: 3) {
            Text(shortMetric(value))
                .font(systemTextFont(
                    20,
                    .semibold,
                    relativeTo: .headline
                ))
                .foregroundStyle(ink)
                .monospacedDigit()
                .lineLimit(1)
            Text(title)
                .font(systemTextFont(
                    11.5,
                    .medium,
                    relativeTo: .caption1
                ))
                .foregroundStyle(gray)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private func shortMetric(_ value: Int?) -> String {
        guard let value else { return "—" }
        let n = max(0, value)
        if n < 10_000 { return "\(n)" }
        let wan = Double(n) / 10_000
        return (
            wan >= 10
                ? String(Int(wan.rounded()))
                : String(format: "%.1f", wan)
        ) + "万"
    }

    private func identitySocialButton(
        title: String,
        symbol: String,
        active: Bool,
        activeTint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            SystemHaptics.light()
            action()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                Text(title)
                    .font(systemTextFont(
                        14,
                        .semibold,
                        relativeTo: .subheadline
                    ))
                    .lineLimit(1)
                    .minimumScaleFactor(0.74)
            }
            .foregroundStyle(active ? Color.white : ink)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                active ? activeTint : C.searchBg,
                in: Capsule()
            )
            .overlay {
                Capsule()
                .stroke(
                    active
                        ? Color.white.opacity(0.20)
                        : hair.opacity(0.72),
                    lineWidth: 0.7
                )
            }
            .shadow(
                color: active
                    ? activeTint.opacity(scheme == .dark ? 0.30 : 0.20)
                    : Color.clear,
                radius: 7,
                y: 3
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.97))
    }

    private func toggleProfileLike() {
        guard !socialActionBusy, !isSelf, !isBot else { return }
        let next = !likedByMe
        socialActionBusy = true
        likedByMe = next
        profileLikeCount = max(
            0,
            profileLikeCount + (next ? 1 : -1)
        )
        if next { SystemHaptics.light() }
        Task { @MainActor in
            if let result = await API.shared.statusLike(userId) {
                likedByMe = result.liked
                profileLikeCount = result.count
            } else {
                likedByMe.toggle()
                profileLikeCount = max(
                    0,
                    profileLikeCount + (next ? -1 : 1)
                )
                app.show(Tr("网络不可用，点赞没有保存"))
            }
            socialActionBusy = false
        }
    }

    private func toggleProfileFollow() {
        guard !socialActionBusy, !isSelf, !isBot else { return }
        let next = !followingUser
        socialActionBusy = true
        followingUser = next
        SystemHaptics.selection()
        Task { @MainActor in
            let ok = await API.shared.feedFollow(
                userId: userId,
                follow: next
            )
            if ok != next {
                followingUser = next ? false : true
                app.show(Tr("网络不可用，关注没有保存"))
            } else {
                app.show(next ? Tr("已关注") : Tr("已取消关注"))
            }
            socialActionBusy = false
        }
    }

    private var secondIcon: String {
        if isBot { return "waveform" }
        switch relation {
        case "friend", "self": return "phone.fill"
        case "incoming": return "person.badge.plus"
        case "requested": return "clock"
        default: return "person.badge.plus"
        }
    }

    private var secondTitle: String {
        if isBot { return Tr("语音通话") }
        switch relation {
        case "friend", "self": return Tr("音视频")
        case "incoming": return Tr("同意申请")
        case "requested": return Tr("申请已发送")
        default: return Tr("添加联系人")
        }
    }

    private var secondEnabled: Bool { relation != "requested" }

    private func secondTap() {
        if isBot {
            onAICall()
            return
        }
        switch relation {
        case "friend", "self":
            askCall = true
        case "incoming":
            onAgree()
        case "requested":
            break
        default:
            onApply()
        }
    }
}

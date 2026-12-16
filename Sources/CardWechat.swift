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

    private var green: Color { OrbitTheme.jade }
    private var pageBg: Color { C.pageBg }
    private var cardBg: Color { C.cardBg }
    private var ink: Color { C.label }
    private var gray: Color { C.subLabel }
    private var hair: Color { C.hairline }
    private var avatarSize: CGFloat { 76 }
    private var nameSize: CGFloat { 24 }
    private var thumbSize: CGFloat { 38 }
    private var rowH: CGFloat { 56 }
    private var btnH: CGFloat { 46 }
    private var radius: CGFloat { 14 }
    private var cardRadius: CGFloat { 24 }
    private var avatarRadius: CGFloat { avatarSize / 2 }

    var body: some View {
        VStack(spacing: 0) {
            nav
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 0) {
                        header
                        premiumDivider
                        momentsRow
                        if !isSelf {
                            premiumDivider
                            buttons
                        }
                    }
                    .background(cardSurface)
                    .clipShape(RoundedRectangle(
                        cornerRadius: cardRadius,
                        style: .continuous
                    ))
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: cardRadius,
                            style: .continuous
                        )
                        .stroke(hair, lineWidth: 0.6)
                    }
                    .shadow(
                        color: Color.black.opacity(
                            scheme == .dark ? 0.22 : 0.06
                        ),
                        radius: 16,
                        y: 6
                    )

                    Spacer(minLength: 28)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 6)
            }
        }
        .background(contactBackdrop)
        .onAppear { withAnimation(.easeOut(duration: 0.30)) { appeared = true } }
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

        .confirmationDialog(Tr("音视频通话"), isPresented: $askCall, titleVisibility: .visible) {
            Button(Tr("语音通话")) { onVoice() }
            Button(Tr("视频通话")) { onVideo() }
            Button(Tr("取消"), role: .cancel) { }
        }
    }

    private var contactBackdrop: some View {
        pageBg.ignoresSafeArea()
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

    private var bioLine: String {
        let value = bio.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty { return value }
        return momentsHint.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func socialMetric(_ value: Int?, title: String) -> some View {
        VStack(spacing: 3) {
            Text(shortMetric(value))
                .font(pf(17, .semibold))
                .foregroundColor(ink)
                .monospacedDigit()
                .lineLimit(1)
            Text(title)
                .font(pf(11.5, .regular))
                .foregroundColor(gray)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }

    private func shortMetric(_ value: Int?) -> String {
        guard let value else { return "—" }
        let n = max(0, value)
        if n < 10_000 { return "\(n)" }
        let wan = Double(n) / 10_000
        return (wan >= 10
                ? String(Int(wan.rounded()))
                : String(format: "%.1f", wan)) + "万"
    }

    private var isSelf: Bool { relation == "self" }

    private func identitySocialButton(
        title: String,
        symbol: String,
        active: Bool,
        activeTint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 13.5, weight: .semibold))
                Text(title)
                    .font(pf(13, .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }
            .foregroundColor(active ? activeTint : ink)
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .background {
                Capsule().fill(
                    active
                        ? activeTint.opacity(scheme == .dark ? 0.15 : 0.09)
                        : XingyanIdentityVisual.chipFill
                )
            }
            .overlay {
                Capsule().stroke(
                    active ? activeTint.opacity(0.28) : hair,
                    lineWidth: 0.7
                )
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func toggleProfileLike() {
        guard !socialActionBusy, !isSelf, !isBot else { return }
        let next = !likedByMe
        socialActionBusy = true
        likedByMe = next
        profileLikeCount = max(0, profileLikeCount + (next ? 1 : -1))
        if next { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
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
        UISelectionFeedbackGenerator().selectionChanged()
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

    private func identityChip(icon: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 8.5, weight: .semibold))
            Text(text)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
        }
        .font(pf(10.5, .medium))
        .foregroundColor(XingyanIdentityVisual.secondaryInk)
        .padding(.horizontal, 7)
        .frame(height: 23)
        .background(Capsule().fill(XingyanIdentityVisual.chipFill))
        .overlay(
            Capsule().stroke(
                XingyanIdentityVisual.hairline,
                lineWidth: 0.6
            )
        )
    }

    private var nav: some View {
        NavBar(title: Tr(isSelf ? "个人名片" : "星言身份"), back: { onClose() }) {
            Button { onMenu() } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 17))
                    .foregroundColor(ink)
                    .frame(width: 54, height: 36)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("更多"))
        }
        .background(Color.clear)
    }

    private var header: some View {
        VStack(spacing: 0) {
            Group {
                if isEyes {
                    JarvisEyesAvatar(size: avatarSize)
                        .frame(width: avatarSize, height: avatarSize)
                        .clipShape(Circle())
                } else {
                    Avatar(
                        path: avatarPath,
                        size: avatarSize,
                        radius: avatarRadius,
                        circle: true
                    )
                }
            }
            .frame(width: avatarSize, height: avatarSize)
            .clipShape(Circle())
            .overlay {
                Circle().stroke(hair, lineWidth: 0.8)
            }
            .contentShape(Circle())
            .onTapGesture { onAvatar() }
            .padding(.bottom, 14)

            if !isSelf {
                Text(isBot ? Tr("星言助手") : relationLabel)
                    .font(pf(11, .semibold))
                    .tracking(0.35)
                    .foregroundColor(gray)
                    .padding(.bottom, 5)
            }

            Text(name)
                .nicknameStyle(.identity)
                .font(pf(nameSize, .semibold))
                .foregroundColor(ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.78)

            Text(cleanUsername)
                .font(pfStyled(
                    size: 12.5,
                    weight: .medium,
                    design: .monospaced
                ))
                .tracking(0.25)
                .foregroundColor(gray)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .padding(.top, 5)
                .copyOnLongPress(cleanUsername) { _ in
                    UISelectionFeedbackGenerator().selectionChanged()
                }

            let location = {
                var seen = Set<String>()
                return [region, networkProvince]
                    .map {
                        $0.trimmingCharacters(
                            in: .whitespacesAndNewlines
                        )
                    }
                    .filter {
                        !$0.isEmpty && $0 != Tr("未知")
                            && seen.insert($0).inserted
                    }
                    .joined(separator: " · ")
            }()
            if !location.isEmpty {
                Text(location)
                    .font(pf(12.5, .medium))
                    .foregroundColor(gray)
                    .lineLimit(1)
                    .padding(.top, 7)
            }

            if !bioLine.isEmpty {
                Text(bioLine)
                    .font(pf(14))
                    .foregroundColor(ink.opacity(0.82))
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 13)
                    .padding(.horizontal, 2)
            }

            if !isSelf, !isBot {
                HStack(spacing: 10) {
                    identitySocialButton(
                        title: likedByMe
                            ? (profileLikeCount > 0
                                ? shortMetric(profileLikeCount)
                                : Tr("已点赞"))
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
                            ? "checkmark" : "person.badge.plus",
                        active: followingUser,
                        activeTint: CheckmarkVisual.blue
                    ) {
                        toggleProfileFollow()
                    }
                }
                .disabled(socialActionBusy)
                .padding(.top, 16)
            }

            HStack(spacing: 0) {
                socialMetric(
                    socialLoaded ? (social?.following ?? 0) : nil,
                    title: Tr("关注")
                )
                Rectangle()
                    .fill(hair)
                    .frame(width: 0.5, height: 24)
                socialMetric(
                    socialLoaded ? (social?.followers ?? 0) : nil,
                    title: Tr("粉丝")
                )
                Rectangle()
                    .fill(hair)
                    .frame(width: 0.5, height: 24)
                socialMetric(
                    socialLoaded
                        ? (social?.likes ?? profileLikeCount)
                        : nil,
                    title: Tr("获赞")
                )
            }
            .padding(.top, 16)
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 2)
        .frame(maxWidth: .infinity)
    }

    private var legacyHeader: some View {
        VStack(alignment: .leading, spacing: 17) {
            if !isSelf {
                HStack(spacing: 7) {
                    XingyanIdentityGlyph(size: 23)
                    Text(isBot ? Tr("星言助手") : "XINGYAN · PERSONAL CARD")
                        .font(pf(9.5, .semibold))
                        .tracking(1.15)
                    Spacer(minLength: 8)
                    Text(relationLabel)
                        .font(pf(10, .semibold))
                        .padding(.horizontal, 8)
                        .frame(height: 23)
                        .background(Capsule().fill(XingyanIdentityVisual.chipFill))
                }
                .foregroundColor(XingyanIdentityVisual.secondaryInk)
            }

            HStack(alignment: .center, spacing: 15) {
                ZStack {
                    if !isSelf {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        green.opacity(scheme == .dark ? 0.18 : 0.12),
                                        cardBg
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    Group {
                        if isEyes {
                            JarvisEyesAvatar(size: avatarSize)
                                .frame(width: avatarSize, height: avatarSize)
                                .clipShape(Circle())
                        } else {
                            Avatar(
                                path: avatarPath,
                                size: avatarSize,
                                radius: avatarSize / 2,
                                circle: true
                            )
                        }
                    }
                    .padding(isSelf ? 0 : 3)
                }
                .frame(
                    width: avatarSize + (isSelf ? 0 : 10),
                    height: avatarSize + (isSelf ? 0 : 10)
                )
                .overlay {
                    if !isSelf {
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(scheme == .dark ? 0.34 : 0.94),
                                        green.opacity(0.32)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.2
                            )
                    }
                }
                .shadow(
                    color: isSelf
                        ? .clear
                        : .black.opacity(scheme == .dark ? 0.34 : 0.10),
                    radius: isSelf ? 0 : 12,
                    y: isSelf ? 0 : 5
                )
                .contentShape(Circle())
                .onTapGesture { onAvatar() }

                VStack(alignment: .leading, spacing: 5) {
                    Text(name)
                        .nicknameStyle(.identity)
                        .font(pf(max(23, nameSize + 3), .bold))
                        .foregroundColor(ink)
                        .lineLimit(2)
                        .minimumScaleFactor(0.78)
                    Text(cleanUsername)
                        .font(pfStyled(size: 11.5, weight: .medium,
                                       design: .monospaced))
                        .tracking(0.36)
                        .foregroundColor(XingyanIdentityVisual.secondaryInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .copyOnLongPress(cleanUsername) { _ in
                            UISelectionFeedbackGenerator().selectionChanged()
                        }
                    if isSelf {
                        let location = [region, networkProvince]
                            .filter {
                                !$0.trimmingCharacters(
                                    in: .whitespacesAndNewlines
                                ).isEmpty
                            }
                            .joined(separator: " · ")
                        if !location.isEmpty {
                            Text(location)
                                .font(pf(11.5, .medium))
                                .foregroundColor(gray)
                                .lineLimit(1)
                        }
                    } else {
                        HStack(spacing: 6) {
                            if !region.isEmpty {
                                identityChip(icon: "location", text: region)
                            }
                            identityChip(icon: "network", text: networkProvince)
                        }
                    }
                }
                Spacer(minLength: 0)
            }

            if !bioLine.isEmpty {
                Text(bioLine)
                    .font(pf(13.5))
                    .foregroundColor(XingyanIdentityVisual.secondaryInk)
                    .lineSpacing(3)
                    .lineLimit(4)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 0) {
                socialMetric(
                    socialLoaded ? (social?.following ?? 0) : nil,
                    title: Tr("关注")
                )
                socialMetric(
                    socialLoaded ? (social?.followers ?? 0) : nil,
                    title: Tr("粉丝")
                )
                socialMetric(
                    socialLoaded
                        ? (social?.likes ?? profileLikeCount)
                        : nil,
                    title: Tr("获赞")
                )
            }
            .padding(.vertical, 2)

            if !isSelf, !isBot {
                HStack(spacing: 9) {
                    identitySocialButton(
                        title: likedByMe
                            ? (profileLikeCount > 0
                                ? shortMetric(profileLikeCount)
                                : Tr("已点赞"))
                            : Tr("点赞"),
                        symbol: likedByMe ? "heart.fill" : "heart",
                        active: likedByMe,
                        activeTint: Color(hex: 0xFF4868)
                    ) {
                        toggleProfileLike()
                    }
                    identitySocialButton(
                        title: followingUser ? Tr("已关注") : Tr("关注"),
                        symbol: followingUser ? "checkmark" : "person.badge.plus",
                        active: followingUser,
                        activeTint: CheckmarkVisual.blue
                    ) {
                        toggleProfileFollow()
                    }
                }
                .disabled(socialActionBusy)
            }

            if !isSelf {
                identityChip(icon: "iphone", text: deviceModel)
            }
        }
        .padding(.horizontal, isSelf ? 16 : 18)
        .padding(.top, isSelf ? 20 : 18)
        .padding(.bottom, 16)
    }

    private var friendInfoCard: some View {
        Button { onRemark() } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(Tr("关系与备注"))
                    .font(pf(15.5, .medium))
                    .foregroundColor(ink)
                Text(Tr("补充备注、电话和标签，并管理联系权限。"))
                    .font(pf(12))
                    .foregroundColor(gray)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func actionRow(_ title: String, _ icon: String,
                           enabled: Bool = true,
                           _ tap: @escaping () -> Void) -> some View {
        Button { tap() } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(enabled ? Color(hex: 0x576B95) : gray)
                    .frame(width: 22)
                Text(title).font(pf(16.5)).foregroundColor(enabled ? ink : gray)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .frame(height: rowH)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private var momentsRow: some View {
        Button { onMoments() } label: {
            HStack(spacing: 12) {
                Image(systemName: "photo.on.rectangle")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(gray)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("朋友圈"))
                        .font(pf(16.5, .medium))
                        .foregroundColor(ink)
                    if !momentsHint.isEmpty {
                        Text(Tr(momentsHint))
                            .font(pf(11.5))
                            .foregroundColor(gray)
                            .lineLimit(1)
                    }
                }

                Spacer(minLength: 8)

                if !thumbs.isEmpty {
                    HStack(spacing: 5) {
                        ForEach(thumbs.prefix(3).indices, id: \.self) { i in
                            RemoteImage(path: thumbs[i])
                                .frame(
                                    width: thumbSize,
                                    height: thumbSize
                                )
                                .clipShape(RoundedRectangle(
                                    cornerRadius: 9,
                                    style: .continuous
                                ))
                        }
                    }
                }

                Chevron(size: 9, line: 1.6)
            }
            .padding(.horizontal, 20)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var legacyMomentsRow: some View {
        Button { onMoments() } label: {
            HStack(spacing: 10) {
                ZStack {
                    Circle().fill(green.opacity(scheme == .dark ? 0.14 : 0.10))
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(green)
                }
                .frame(width: 32, height: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("朋友圈"))
                        .font(pf(15.5, .medium))
                        .foregroundColor(ink)
                    Text(momentsHint.isEmpty ? Tr("最近动态") : Tr(momentsHint))
                        .font(pf(10.5))
                        .foregroundColor(gray)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                if !thumbs.isEmpty {
                    HStack(spacing: 5) {
                        ForEach(thumbs.prefix(3).indices, id: \.self) { i in
                            RemoteImage(path: thumbs[i])
                                .frame(width: thumbSize, height: thumbSize)
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                    }
                }
                Chevron(size: 9, line: 1.6)
            }
            .padding(.horizontal, 18)
            .frame(height: max(rowH, 64))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var buttons: some View {
        HStack(spacing: 10) {
            Button { onMessage() } label: {
                HStack(spacing: 7) {
                    Image(systemName: "bubble.left.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text(Tr("发消息"))
                        .font(pf(15.5, .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: btnH)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(green)
                )
            }
            .buttonStyle(.plain)

            Button { secondTap() } label: {
                HStack(spacing: 7) {
                    Image(systemName: secondIcon)
                        .font(.system(size: 14, weight: .semibold))
                    Text(secondTitle)
                        .font(pf(14.5, .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                }
                .foregroundColor(secondEnabled ? ink : gray)
                .frame(maxWidth: .infinity)
                .frame(height: btnH)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(XingyanIdentityVisual.chipFill)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(hair, lineWidth: 0.6)
                }
            }
            .buttonStyle(.plain)
            .disabled(!secondEnabled)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private var legacyButtons: some View {
        HStack(spacing: 10) {
            Button { onMessage() } label: {
                HStack(spacing: 7) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text(Tr("发消息"))
                        .font(pf(15.5, .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: btnH)
                .background(Capsule().fill(green))
                .overlay(Capsule().stroke(Color.white.opacity(0.20), lineWidth: 0.7))
            }
            .buttonStyle(.plain)

            Button { secondTap() } label: {
                HStack(spacing: 7) {
                    Image(systemName: secondIcon)
                        .font(.system(size: 14, weight: .semibold))
                    Text(secondTitle)
                        .font(pf(14.5, .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                }
                .foregroundColor(secondEnabled ? green : gray)
                .frame(maxWidth: .infinity)
                .frame(height: btnH)
                .background(Capsule().fill(C.cardBg.opacity(scheme == .dark ? 0.18 : 0.54)))
                .overlay(Capsule().stroke(secondEnabled ? green.opacity(0.30) : hair,
                                          lineWidth: 0.8))
            }
            .buttonStyle(.plain)
            .disabled(!secondEnabled)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
    }

    private var secondIcon: String {
        if isBot { return "waveform" }
        switch relation {
        case "friend", "self": return "phone.fill"
        case "incoming":       return "person.badge.plus"
        case "requested":      return "clock"
        default:               return "person.badge.plus"
        }
    }

    private var premiumDivider: some View {
        Rectangle()
            .fill(hair)
            .frame(height: 0.5)
            .padding(.horizontal, 20)
    }

    private var secondTitle: String {
        if isBot { return Tr("语音通话") }
        switch relation {
        case "friend", "self": return Tr("音视频")
        case "incoming":       return Tr("同意申请")
        case "requested":      return Tr("申请已发送")
        default:               return Tr("添加联系人")
        }
    }

    private var secondEnabled: Bool { relation != "requested" }

    private func secondTap() {
        if isBot { onAICall(); return }
        switch relation {
        case "friend", "self": askCall = true
        case "incoming":       onAgree()
        case "requested":      break
        default:               onApply()
        }
    }

    private func row(_ title: String, _ value: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(spacing: 10) {
                Text(title)
                    .font(pf(16))
                    .foregroundColor(ink)
                Spacer(minLength: 8)
                if !value.isEmpty {
                    Text(value)
                        .font(pf(14))
                        .foregroundColor(gray)
                        .lineLimit(1)
                }
                Chevron(size: 9, line: 1.6)
            }
            .padding(.horizontal, 16)
            .frame(height: rowH)
            .background(cardBg)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .background(cardBg)
            .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))

            .shadow(color: .black.opacity(scheme == .dark ? 0.45 : 0.045), radius: 7, y: 1.5)
    }

    private var hairline: some View {
        Rectangle().fill(hair).frame(height: 0.6).padding(.leading, 16)
    }

    private var gap: some View {
        Rectangle().fill(pageBg).frame(height: 8)
    }
}

private struct ContactIdentityMark: View {
    let accent: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(accent)
            HStack(spacing: 4) {
                Capsule().fill(Color(hex: 0x07351C)).frame(width: 2.6, height: 6.5)
                Capsule().fill(Color(hex: 0x07351C)).frame(width: 2.6, height: 6.5)
            }
            .offset(y: 1)
        }
    }
}

private struct ContactOrbitMotif: View {
    let accent: Color
    let ink: Color

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height) * 0.92
            ZStack {
                Ellipse()
                    .trim(from: 0.02, to: 0.78)
                    .stroke(ink.opacity(0.18),
                            style: StrokeStyle(lineWidth: 0.8, dash: [3, 6]))
                    .frame(width: side, height: side * 0.42)
                    .rotationEffect(.degrees(-18))
                    .position(x: geo.size.width * 0.68, y: geo.size.height * 0.42)
                Ellipse()
                    .trim(from: 0.18, to: 0.92)
                    .stroke(accent.opacity(0.30),
                            style: StrokeStyle(lineWidth: 0.8, dash: [1, 5]))
                    .frame(width: side * 0.70, height: side * 0.28)
                    .rotationEffect(.degrees(16))
                    .position(x: geo.size.width * 0.70, y: geo.size.height * 0.45)
                HStack(spacing: 8) {
                    Capsule().fill(accent.opacity(0.72)).frame(width: 5, height: 13)
                    Capsule().fill(accent.opacity(0.72)).frame(width: 5, height: 13)
                }
                .rotationEffect(.degrees(-16))
                .position(x: geo.size.width * 0.83, y: geo.size.height * 0.66)
            }
        }
    }
}

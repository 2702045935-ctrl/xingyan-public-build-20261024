import SwiftUI
import UIKit

private enum LoginCapsuleMetrics {
    static let height: CGFloat = 60
    static let iconSize: CGFloat = 17.5
    static let iconColumn: CGFloat = 24
    static let spacing: CGFloat = 9
    static let horizontalInset: CGFloat = 20
}

struct HarmonyLoginView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var brandName = "星言"
    @State private var brandSubtitle = "让每一句真心，都有回应"
    @State private var logoPath = ""
    @State private var agreed = false
    @State private var busy = false
    @State private var message = ""
    @State private var appeared = false

    @State private var showPhone = false
    @State private var showPassword = false
    @State private var showPair = false
    @State private var showRegister = false
    @State private var showReset = false
    @State private var showUnban = false
    @State private var showTerms = false
    @State private var showHelp = false
    @State private var termsKind = 0
    @State private var inlinePassword = false
    @State private var inlineUsername = ""
    @State private var inlinePasswordValue = ""
    @State private var inlinePasswordVisible = false
    @StateObject private var appleSignIn = AppleSignInCoordinator()

    private var loginGreen: Color { LoginTheme.loginGreen }
    private var seaBlue: Color { LoginTheme.seaBlue }
    private var canvas: Color {
        scheme == .dark ? LoginTheme.darkCanvas : LoginTheme.lightCanvas
    }
    private var cardFill: Color { LoginTheme.cardBg(scheme) }

    private var savedAccount: SavedAccount? {
        app.accounts.first
    }

    var body: some View {
        ZStack {
            canvas.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    hero
                        .padding(.top, max(52, L.safeTop + 38))

                    loginMethods
                        .padding(.top, 34)

                    agreement
                        .padding(.top, 26)

                    if !message.isEmpty {
                        Label(message, systemImage: "exclamationmark.circle.fill")
                            .font(.footnote)
                            .foregroundStyle(C.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 18)
                            .transition(.opacity)
                    }

                    loginFooter
                        .padding(.top, 30)

                    Spacer(minLength: 28)
                }
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 22)
                .padding(.bottom, max(24, L.safeBottom))
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared || reduceMotion ? 0 : 8)
            }
            .scrollDismissesKeyboard(.interactively)

            if busy || appleSignIn.busy {
                ZStack {
                    Color.black.opacity(scheme == .dark ? 0.30 : 0.08)
                        .ignoresSafeArea()
                    HStack(spacing: 11) {
                        ProgressView()
                            .tint(loginGreen)
                        Text(Tr("正在登录…"))
                            .font(.subheadline.weight(.medium))
                    }
                    .padding(.horizontal, 20)
                    .frame(height: 58)
                    .background(.regularMaterial)
                    .clipShape(Capsule())
                    .shadow(color: .black.opacity(0.12), radius: 16, y: 7)
                }
                .transition(.opacity)
                .zIndex(4)
            }
        }
        .animation(
            reduceMotion ? nil : .easeOut(duration: 0.18),
            value: busy
        )
        .task { await loadBranding() }
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(.easeOut(duration: 0.30)) { appeared = true }
            }
        }
        .sheet(isPresented: $showPhone) {
            PhoneLoginView {
                showPhone = false
                withAnimation(.easeOut(duration: 0.18)) {
                    inlinePassword = true
                }
            }
                .environmentObject(app)
        }
        .sheet(isPresented: $showPair) {
            PairSheet()
        }
        .sheet(isPresented: $showPassword) {
            AccountLoginSheet(mode: .password)
                .environmentObject(app)
        }
        .sheet(isPresented: $showRegister) {
            RegisterSheet()
                .environmentObject(app)
        }
        .sheet(isPresented: $showReset) {
            ResetPasswordSheet()
        }
        .sheet(isPresented: $showUnban) {
            UnbanSheet(preUser: "", prePass: "")
                .environmentObject(app)
        }
        .sheet(isPresented: $showTerms) {
            TermsSheet(kind: termsKind)
        }
        .confirmationDialog(
            Tr("登录帮助"),
            isPresented: $showHelp,
            titleVisibility: .visible
        ) {
            Button(Tr("找回密码")) { showReset = true }
            Button(Tr("账号解封")) { showUnban = true }
            Button(Tr("取消"), role: .cancel) {}
        }
    }

    private var topBar: some View {
        HStack {
            Spacer(minLength: 0)
            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showHelp = true
            } label: {
                Label(Tr("帮助"), systemImage: "questionmark.circle")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .frame(height: 36)
                    .background(cardFill, in: Capsule())
            }
            .buttonStyle(HarmonyLoginPressStyle())
        }
        .padding(.top, 8)
    }

    private var hero: some View {
        VStack(spacing: 14) {
            ZStack {
                if savedAccount == nil {
                    brandAura
                }
                if let account = savedAccount {
                    Button {
                        requireAgreement { quickLogin(account) }
                    } label: {
                        heroIdentity
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("使用已保存账号继续登录"))
                } else {
                    heroIdentity
                }
            }

            Text(brandName)
                .font(.system(size: 28, weight: .bold))
                .tracking(-0.45)
                .foregroundStyle(.primary)

            Text(brandSubtitle)
                .font(.system(size: 14.5))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .lineLimit(2)

            if savedAccount != nil {
                Text(Tr("点击头像继续登录"))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var brandAura: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [loginGreen.opacity(0.20), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 88
                    )
                )
                .frame(width: 176, height: 176)
                .offset(x: -26, y: -18)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [seaBlue.opacity(0.16), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 76
                    )
                )
                .frame(width: 152, height: 152)
                .offset(x: 38, y: 3)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [seaBlue.opacity(0.10), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 66
                    )
                )
                .frame(width: 132, height: 132)
                .offset(x: 6, y: 46)
        }
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private var heroIdentity: some View {
        if let account = savedAccount {
            ZStack(alignment: .bottomTrailing) {
                Avatar(
                    path: account.avatar,
                    size: 88,
                    radius: UIConfig.avatarCircle ? 44 : 24,
                    circle: UIConfig.avatarCircle
                )
                .overlay {
                    if UIConfig.avatarCircle {
                        Circle().stroke(Color.primary.opacity(0.07), lineWidth: 0.7)
                    } else {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Color.primary.opacity(0.07), lineWidth: 0.7)
                    }
                }
                .shadow(color: Color.black.opacity(0.11), radius: 14, y: 7)

                compactBrandBadge
                    .offset(x: 5, y: 5)
            }
        } else {
            brandMark
                .frame(width: 88, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.primary.opacity(0.07), lineWidth: 0.7)
                }
                .shadow(color: Color.black.opacity(0.11), radius: 14, y: 7)
        }
    }

    @ViewBuilder
    private var compactBrandBadge: some View {
        Group {
            if let image = UIImage(named: "LaunchLogo") {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
            } else if let icon = AppIconImage.image {
                Image(uiImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
            } else {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(loginGreen)
            }
        }
        .frame(width: 22, height: 22)
        .padding(4)
        .background(canvas, in: Circle())
        .shadow(color: Color.black.opacity(0.10), radius: 4, y: 2)
    }

    @ViewBuilder
    private var brandMark: some View {
        if !logoPath.isEmpty {
            RemoteImage(path: logoPath, icon: "message.fill", mode: .fill)
        } else if let icon = AppIconImage.image {
            Image(uiImage: icon)
                .resizable()
                .interpolation(.high)
        } else {
                Image(systemName: "message.fill")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(loginGreen)
        }
    }

    private var loginMethods: some View {
        VStack(spacing: 12) {
            if inlinePassword {
                inlinePasswordPanel
            } else {
            primaryLoginCapsule(
                title: Tr("微信登录"),
                symbol: "message.fill",
                background: loginGreen,
                foreground: .white,
                border: Color.white.opacity(0.13),
                shadow: loginGreen.opacity(0.22)
            ) {
                requireAgreement { loginWithWechat() }
            }

            primaryLoginCapsule(
                title: Tr("通过 Apple 登录"),
                symbol: "apple.logo",
                background: scheme == .dark ? .white : .black,
                foreground: scheme == .dark ? .black : .white,
                border: Color.white.opacity(scheme == .dark ? 0.20 : 0.08),
                shadow: Color.black.opacity(scheme == .dark ? 0.20 : 0.14)
            ) {
                requireAgreement { startAppleLogin() }
            }

            primaryLoginCapsule(
                title: Tr("手机号登录"),
                symbol: "phone.fill",
                background: cardFill,
                foreground: .primary,
                border: Color.primary.opacity(0.10),
                shadow: Color.black.opacity(scheme == .dark ? 0.12 : 0.06)
            ) {
                requireAgreement { showPhone = true }
            }

            HStack(spacing: 18) {
                Button(Tr("账号密码登录")) {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    requireAgreement {
                        withAnimation(.easeOut(duration: 0.18)) {
                            inlinePassword = true
                        }
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(seaBlue)

                Rectangle()
                    .fill(Color.primary.opacity(0.12))
                    .frame(width: 1, height: 12)

                Button(Tr("其他登录方式")) {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showHelp = true
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
            .font(.system(size: 12.5, weight: .medium))
            .padding(.top, 2)
            }
        }
    }

    private var inlinePasswordPanel: some View {
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                TextField(Tr("星言号 / 手机号 / 邮箱"), text: $inlineUsername)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.username)
                    .font(.system(size: 15.5, weight: .medium))
                    .padding(.horizontal, 17)
                    .frame(height: 58)

                Rectangle()
                    .fill(Color.primary.opacity(0.08))
                    .frame(height: 0.6)
                    .padding(.horizontal, 17)

                HStack(spacing: 0) {
                    Group {
                        if inlinePasswordVisible {
                            TextField(Tr("密码"), text: $inlinePasswordValue)
                        } else {
                            SecureField(Tr("密码"), text: $inlinePasswordValue)
                        }
                    }
                    .textContentType(.password)
                    .font(.system(size: 15.5, weight: .medium))
                    .padding(.leading, 17)

                    Button {
                        inlinePasswordVisible.toggle()
                    } label: {
                        Image(systemName: inlinePasswordVisible
                              ? "eye.slash" : "eye")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.secondary)
                            .frame(width: 46, height: 46)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 4)
                }
                .frame(height: 58)
            }
            .background(cardFill, in: RoundedRectangle(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.primary.opacity(0.075), lineWidth: 0.7)
            }

            Button {
                submitInlinePassword()
            } label: {
                HStack(spacing: 8) {
                    if busy {
                        ProgressView()
                            .tint(.white)
                    }
                    Text(busy ? Tr("正在登录…") : Tr("登录"))
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: LoginCapsuleMetrics.height)
                .background {
                    let fill = inlinePasswordReady
                        ? loginGreen
                        : Color.primary.opacity(0.10)
                    Capsule(style: .continuous)
                        .fill(fill)
                        .overlay {
                            Capsule(style: .continuous)
                                .fill(
                                    LinearGradient(
                                        stops: [
                                            .init(color: .white.opacity(0.16),
                                                  location: 0),
                                            .init(color: .clear,
                                                  location: 0.44),
                                            .init(color: .black.opacity(0.06),
                                                  location: 1)
                                        ],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                        }
                }
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(
                            inlinePasswordReady
                                ? Color.white.opacity(0.13)
                                : Color.primary.opacity(0.07),
                            lineWidth: 0.7
                        )
                }
                .shadow(
                    color: inlinePasswordReady
                        ? loginGreen.opacity(0.20)
                        : .clear,
                    radius: 12,
                    y: 6
                )
            }
            .buttonStyle(HarmonyLoginPressStyle())
            .disabled(!inlinePasswordReady)

            HStack(spacing: 18) {
                Button(Tr("手机号登录")) {
                    withAnimation(.easeOut(duration: 0.18)) {
                        inlinePassword = false
                    }
                }
                .foregroundStyle(seaBlue)
                .buttonStyle(.plain)

                Rectangle()
                    .fill(Color.primary.opacity(0.12))
                    .frame(width: 1, height: 12)

                Button(Tr("忘记密码？")) {
                    showReset = true
                }
                .foregroundStyle(.secondary)
                .buttonStyle(.plain)
            }
            .font(.system(size: 12.5, weight: .medium))
            .padding(.top, 2)
        }
    }

    private var inlinePasswordReady: Bool {
        agreed
            && inlineUsername.trimmingCharacters(in: .whitespacesAndNewlines).count >= 3
            && inlinePasswordValue.count >= 6
            && !busy
    }

    private func submitInlinePassword() {
        guard inlinePasswordReady else { return }
        busy = true
        message = ""
        Task {
            do {
                try await app.login(
                    username: inlineUsername.trimmingCharacters(
                        in: .whitespacesAndNewlines
                    ),
                    password: inlinePasswordValue
                )
                inlinePasswordValue = ""
                busy = false
            } catch {
                busy = false
                let detail = (error as? APIError)?.errorDescription
                    ?? error.localizedDescription
                message = detail
                if detail.contains("安全验证")
                    || detail.contains("滑块") {
                    showPassword = true
                }
            }
        }
    }

    private func savedAccountButton(_ account: SavedAccount) -> some View {
        Button {
            requireAgreement { quickLogin(account) }
        } label: {
            HStack(spacing: 14) {
                Avatar(
                    path: account.avatar,
                    size: 48,
                    radius: UIConfig.avatarCircle ? 24 : 13,
                    circle: UIConfig.avatarCircle
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text(account.nickname.isEmpty ? account.username : account.nickname)
                        .font(.system(size: 16.5, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(Tr("上次登录"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                Text(Tr("继续登录"))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(loginGreen)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(loginGreen.opacity(0.10), in: Capsule())
            }
            .padding(.horizontal, 15)
            .frame(height: 74)
            .background(cardFill)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.primary.opacity(0.065), lineWidth: 0.7)
            }
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(HarmonyLoginPressStyle())
    }

    private func primaryLoginCapsule(
        title: String,
        symbol: String,
        background: Color,
        foreground: Color,
        border: Color,
        shadow: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            HStack(spacing: LoginCapsuleMetrics.spacing) {
                Image(systemName: symbol)
                    .font(.system(size: LoginCapsuleMetrics.iconSize,
                                  weight: .semibold))
                    .foregroundStyle(foreground)
                    .frame(width: LoginCapsuleMetrics.iconColumn)

                Text(title)
                    .font(.system(size: 16.5, weight: .semibold))
                    .tracking(-0.08)
                    .foregroundStyle(foreground)
            }
            .padding(.horizontal, LoginCapsuleMetrics.horizontalInset)
            .frame(maxWidth: .infinity)
            .frame(height: LoginCapsuleMetrics.height)
            .background {
                Capsule(style: .continuous)
                    .fill(background)
                    .overlay {
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    stops: [
                                        .init(
                                            color: .white.opacity(
                                                scheme == .dark ? 0.10 : 0.16
                                            ),
                                            location: 0
                                        ),
                                        .init(color: .clear, location: 0.44),
                                        .init(
                                            color: .black.opacity(0.06),
                                            location: 1
                                        )
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
            }
            .overlay {
                Capsule(style: .continuous)
                    .strokeBorder(border, lineWidth: 0.75)
            }
            .shadow(color: shadow, radius: 12, y: 6)
            .contentShape(Capsule(style: .continuous))
        }
        .buttonStyle(HarmonyLoginPressStyle())
    }

    private var secondaryActions: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            showRegister = true
        } label: {
            Text(Tr("注册新账号"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(loginGreen)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }

    private var loginFooter: some View {
        secondaryActions
    }

    private var agreement: some View {
        HStack(alignment: .top, spacing: 9) {
            Button {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.14)) {
                    agreed.toggle()
                }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                message = ""
            } label: {
                Image(systemName: agreed ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(
                        agreed
                            ? seaBlue
                            : Color.secondary.opacity(0.65)
                    )
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("同意用户协议和隐私政策"))

            Text(.init("我已阅读并同意 [《用户协议》](terms://0)、[《隐私政策》](terms://1) 和 [《未成年人个人信息保护规则》](terms://2)"))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .tint(seaBlue)
                .environment(\.openURL, OpenURLAction { url in
                    if url.scheme == "terms" {
                        termsKind = Int(url.host ?? "0") ?? 0
                        showTerms = true
                    }
                    return .handled
                })
                .padding(.top, 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func requireAgreement(_ action: () -> Void) {
        guard agreed else {
            message = Tr("请先勾选并同意用户协议和隐私政策")
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }
        message = ""
        action()
    }

    private func quickLogin(_ account: SavedAccount) {
        let token = AccountStore.token(for: account.username)
        guard !token.isEmpty else {
            message = Tr("这个账号需要重新登录")
            showPassword = true
            return
        }
        busy = true
        message = ""
        Task { @MainActor in
            let ok = await app.quickLogin(
                token: token,
                username: account.username,
                switchingAccount: false
            )
            if !ok {
                busy = false
                message = Tr("登录状态已过期，请重新输入密码")
                showPassword = true
            }
        }
    }

    private func loadBranding() async {
        for attempt in 0..<4 {
            if let branding = await API.shared.branding() {
                LoginTheme.apply(branding)
                app.sliderLogin = branding.sliderLogin ?? true
                if let name = branding.harmonyLogin?.appName
                    ?? branding.login?.appName
                    ?? branding.appName,
                   !name.isEmpty {
                    brandName = name
                }
                if let subtitle = branding.harmonyLogin?.subTitle
                    ?? branding.login?.subTitle,
                   !subtitle.isEmpty {
                    brandSubtitle = subtitle
                }
                if let logo = branding.harmonyLogin?.logo
                    ?? branding.login?.logo
                    ?? branding.logo,
                   !logo.isEmpty {
                    logoPath = logo
                }
                return
            }
            if attempt < 3 {
                try? await Task.sleep(nanoseconds: 1_500_000_000)
            }
        }
    }

    private func loginWithWechat() {
        showPair = true
    }

    private func startAppleLogin() {
        message = ""
        busy = true
        appleSignIn.start { result in
            switch result {
            case .success(let user):
                Task { @MainActor in
                    await app.finishLogin(user)
                    busy = false
                }
            case .failure(let error):
                busy = false
                if !(error is CancellationError) {
                    message = (error as? APIError)?.errorDescription
                        ?? error.localizedDescription
                }
            }
        }
    }
}

private struct HarmonyLoginPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.025 : 0)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

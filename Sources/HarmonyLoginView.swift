import SwiftUI
import UIKit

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
    @State private var showRegister = false
    @State private var showReset = false
    @State private var showUnban = false
    @State private var showTerms = false
    @State private var showHelp = false
    @State private var termsKind = 0

    private var accent: Color { Color(hex: 0x25D366) }
    private var canvas: Color { Color(uiColor: .systemBackground) }
    private var cardFill: Color {
        scheme == .dark
            ? Color(hex: 0x1C1C1E)
            : Color(uiColor: .secondarySystemBackground)
    }

    private var savedAccount: SavedAccount? {
        app.accounts.first
    }

    var body: some View {
        ZStack {
            canvas.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    topBar
                    hero
                        .padding(.top, 58)

                    loginMethods
                        .padding(.top, 42)

                    secondaryActions
                        .padding(.top, 24)

                    agreement
                        .padding(.top, 34)

                    if !message.isEmpty {
                        Label(message, systemImage: "exclamationmark.circle.fill")
                            .font(.footnote)
                            .foregroundStyle(C.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 18)
                            .transition(.opacity)
                    }

                    Text(Tr("找回账号"))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.top, 24)
                        .onTapGesture {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            showHelp = true
                        }

                    Spacer(minLength: 42)
                }
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 22)
                .padding(.bottom, max(24, L.safeBottom))
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared || reduceMotion ? 0 : 8)
            }
            .scrollDismissesKeyboard(.interactively)

            if busy {
                ZStack {
                    Color.black.opacity(scheme == .dark ? 0.30 : 0.08)
                        .ignoresSafeArea()
                    HStack(spacing: 11) {
                        ProgressView()
                            .tint(accent)
                        Text(Tr("正在登录…"))
                            .font(.subheadline.weight(.medium))
                    }
                    .padding(.horizontal, 20)
                    .frame(height: 54)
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
            PhoneLoginView()
                .environmentObject(app)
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
            heroIdentity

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
        }
        .frame(maxWidth: .infinity)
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
                    .foregroundStyle(accent)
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
                .background(accent)
        }
    }

    private var loginMethods: some View {
        VStack(spacing: 10) {
            if let savedAccount {
                savedAccountButton(savedAccount)
            }

            loginMethodButton(
                title: Tr("手机号登录"),
                symbol: "iphone"
            ) {
                requireAgreement { showPhone = true }
            }

            loginMethodButton(
                title: Tr("账号密码登录"),
                symbol: "person.crop.circle"
            ) {
                requireAgreement { showPassword = true }
            }

            loginMethodButton(
                title: Tr("其他登录方式"),
                symbol: "ellipsis"
            ) {
                showHelp = true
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
                    .foregroundStyle(accent)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(accent.opacity(0.10), in: Capsule())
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

    private func loginMethodButton(
        title: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.primary)
                    .frame(width: 22)

                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 22)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(cardFill, in: Capsule())
            .overlay {
                Capsule()
                    .stroke(Color.primary.opacity(0.065), lineWidth: 0.7)
            }
            .contentShape(Capsule())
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
                .foregroundStyle(accent)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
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
                            ? CheckmarkVisual.blue
                            : Color.secondary.opacity(0.65)
                    )
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("同意用户协议和隐私政策"))

            Text(.init("我已阅读并同意 [《用户协议》](terms://0) 和 [《隐私政策》](terms://1)"))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .tint(accent)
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
}

private struct HarmonyLoginPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.982 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

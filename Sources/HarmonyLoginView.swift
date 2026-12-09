import SwiftUI
import UIKit

struct HarmonyLoginView: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var focus: Field?

    private enum Field: Hashable { case phone, code, user, pass }
    private enum Mode: String, CaseIterable, Hashable {
        case phone
        case password
    }

    @State private var mode: Mode = .phone
    @State private var phone = UserDefaults.standard.string(forKey: "chris.lastPhone") ?? ""
    @State private var code = ""
    @State private var user = ""
    @State private var pass = ""
    @State private var busy = false
    @State private var codeSent = false
    @State private var countdown = 0
    @State private var agreed = false
    @State private var message = ""
    @State private var hint = ""
    @State private var brandName = "星言"
    @State private var brandSubtitle = "让每一句真心，都有回应"
    @State private var logoPath = ""
    @State private var showPassword = false
    @State private var sliderTicket = ""
    @State private var sliderSeed = 0
    @State private var showSlider = false
    @State private var showReset = false
    @State private var showUnban = false
    @State private var showRegister = false
    @State private var showTerms = false
    @State private var termsKind = 0
    @State private var appeared = false
    @State private var countdownTask: Task<Void, Never>?

    private var validPhone: Bool {
        phone.range(of: #"^1[3-9]\d{9}$"#, options: .regularExpression) != nil
    }

    private var canPrimary: Bool {
        guard agreed, !busy else { return false }
        switch mode {
        case .password:
            return !user.trimmingCharacters(in: .whitespaces).isEmpty && !pass.isEmpty
        case .phone:
            if !validPhone { return false }
            return !codeSent || code.count == 6
        }
    }

    private var primaryTitle: String {
        if busy { return Tr("请稍候…") }
        if mode == .password || codeSent { return Tr("登录") }
        return Tr("获取验证码")
    }

    private var ink: Color { Color.primary }
    private var subInk: Color { Color.secondary }
    private var accent: Color { Color(hex: 0x25D366) }
    private var groupedSurface: Color {
        Color(uiColor: .secondarySystemGroupedBackground)
    }
    private var canvas: Color { Color(uiColor: .systemGroupedBackground) }

    var body: some View {
        ZStack {
            loginCanvas

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    modePicker
                        .padding(.top, 28)
                    fieldGroup
                        .padding(.top, 16)
                    feedbackArea
                        .padding(.top, 12)
                    primaryButton
                        .padding(.top, 20)
                    registerButton
                        .padding(.top, 14)
                    recoveryLinks
                        .padding(.top, 18)
                    termsArea
                        .padding(.top, 28)
                    Spacer(minLength: 40)
                }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, max(28, L.safeBottom))
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared || reduceMotion ? 0 : 8)
            }
            .scrollDismissesKeyboard(.interactively)

            if busy {
                busyOverlay
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    .zIndex(4)
            }
        }
        .animation(
            reduceMotion ? .linear(duration: 0.01) : .easeOut(duration: 0.18),
            value: busy
        )
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(.easeOut(duration: 0.32)) { appeared = true }
            }
            loadBranding()
        }
        .onDisappear { countdownTask?.cancel() }
        .sheet(isPresented: $showSlider) {
            SliderSheet(freshKey: sliderSeed) { ticket in
                sliderTicket = ticket
                showSlider = false
                primaryAction()
            }
        }
        .sheet(isPresented: $showReset) { ResetPasswordSheet() }
        .sheet(isPresented: $showUnban) {
            UnbanSheet(preUser: user, prePass: pass)
        }
        .sheet(isPresented: $showRegister) {
            RegisterSheet().environmentObject(app)
        }
        .sheet(isPresented: $showTerms) { TermsSheet(kind: termsKind) }
    }

    private var loginCanvas: some View {
        ZStack(alignment: .topTrailing) {
            canvas.ignoresSafeArea()
            RadialGradient(
                colors: [
                    accent.opacity(scheme == .dark ? 0.10 : 0.07),
                    Color.clear
                ],
                center: .topTrailing,
                startRadius: 0,
                endRadius: 330
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                brandIcon
                    .frame(width: 50, height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .stroke(Color.primary.opacity(0.07), lineWidth: 0.6)
                    }
                    .shadow(color: Color.black.opacity(0.12), radius: 10, y: 4)

                VStack(alignment: .leading, spacing: 3) {
                    Text(brandName)
                        .font(.headline)
                        .foregroundStyle(ink)
                    Text(brandSubtitle)
                        .font(.footnote)
                        .foregroundStyle(subInk)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }

            Text(Tr("登录"))
                .font(.system(.largeTitle, design: .default, weight: .bold))
                .tracking(-0.5)
                .foregroundStyle(ink)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private var brandIcon: some View {
        if !logoPath.isEmpty {
            RemoteImage(path: logoPath, icon: "message.fill", mode: .fill)
        } else if let icon = AppIconImage.image {
            Image(uiImage: icon)
                .resizable()
                .interpolation(.high)
        } else {
            Image(systemName: "message.fill")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(accent)
        }
    }

    private var modePicker: some View {
        Picker(Tr("登录方式"), selection: $mode) {
            Text(Tr("手机号")).tag(Mode.phone)
            Text(Tr("账号密码")).tag(Mode.password)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(Tr("登录方式"))
        .onChange(of: mode) { _ in
            UISelectionFeedbackGenerator().selectionChanged()
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 0.2)) {
                    message = ""
                    hint = ""
                    focus = nil
                }
            } else {
                message = ""
                hint = ""
                focus = nil
            }
        }
    }

    private var fieldGroup: some View {
        VStack(spacing: 0) {
            if mode == .phone {
                phoneFields
            } else {
                passwordFields
            }
        }
        .background(groupedSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.primary.opacity(0.065), lineWidth: 0.7)
        }
        .animation(
            reduceMotion ? nil : .easeInOut(duration: 0.2),
            value: codeSent
        )
    }

    @ViewBuilder
    private var phoneFields: some View {
        inputRow(icon: "iphone", focused: focus == .phone) {
            Text("+86")
                .font(.body.monospacedDigit())
                .foregroundStyle(ink)

            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(width: 0.7, height: 22)

            TextField(Tr("手机号"), text: $phone)
                .keyboardType(.phonePad)
                .textContentType(.telephoneNumber)
                .focused($focus, equals: .phone)
                .font(.body)
                .foregroundStyle(ink)
                .tint(accent)
                .submitLabel(.next)
                .onSubmit {
                    if codeSent {
                        focus = .code
                    } else {
                        primaryAction()
                    }
                }
                .onChange(of: phone) { value in
                    let normalized = String(value.filter(\.isNumber).prefix(11))
                    if normalized != value { phone = normalized }
                    message = ""
                    if codeSent {
                        code = ""
                        codeSent = false
                        countdown = 0
                        countdownTask?.cancel()
                        hint = ""
                    }
                }
        }

        if codeSent {
            rowDivider
            inputRow(icon: "number", focused: focus == .code) {
                TextField(Tr("6 位验证码"), text: $code)
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .focused($focus, equals: .code)
                    .font(.body.monospacedDigit())
                    .foregroundStyle(ink)
                    .tint(accent)
                    .submitLabel(.go)
                    .onSubmit { login() }
                    .onChange(of: code) { value in
                        code = String(value.filter(\.isNumber).prefix(6))
                        message = ""
                    }

                Button {
                    guard countdown == 0, !busy else { return }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    requestCode()
                } label: {
                    Text(countdown > 0 ? "\(countdown) 秒" : Tr("重新获取"))
                        .font(.subheadline.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(countdown > 0 ? subInk : accent)
                        .frame(minWidth: 54, minHeight: 44)
                }
                .buttonStyle(.borderless)
                .disabled(countdown > 0 || busy)
            }
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    @ViewBuilder
    private var passwordFields: some View {
        inputRow(icon: "person", focused: focus == .user) {
            TextField(Tr("账号 / 星言号"), text: $user)
                .textContentType(.username)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($focus, equals: .user)
                .font(.body)
                .foregroundStyle(ink)
                .tint(accent)
                .submitLabel(.next)
                .onSubmit { focus = .pass }
                .onChange(of: user) { _ in message = "" }
        }

        rowDivider

        inputRow(icon: "lock", focused: focus == .pass) {
            Group {
                if showPassword {
                    TextField(Tr("密码"), text: $pass)
                } else {
                    SecureField(Tr("密码"), text: $pass)
                }
            }
            .textContentType(.password)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .privacySensitive()
            .focused($focus, equals: .pass)
            .font(.body)
            .foregroundStyle(ink)
            .tint(accent)
            .submitLabel(.go)
            .onSubmit { login() }
            .onChange(of: pass) { _ in message = "" }

            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                showPassword.toggle()
                if focus == .pass {
                    DispatchQueue.main.async { focus = .pass }
                }
            } label: {
                Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(subInk)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(showPassword ? Tr("隐藏密码") : Tr("显示密码"))
        }
    }

    private func inputRow<Content: View>(
        icon: String,
        focused: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(focused ? accent : subInk)
                .frame(width: 22)

            HStack(spacing: 10) {
                content()
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 58)
        .background(focused ? accent.opacity(scheme == .dark ? 0.10 : 0.055) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture {
            switch icon {
            case "iphone": focus = .phone
            case "number": focus = .code
            case "person": focus = .user
            case "lock": focus = .pass
            default: break
            }
        }
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.075))
            .frame(height: 0.6)
            .padding(.leading, 50)
    }

    @ViewBuilder
    private var feedbackArea: some View {
        if !message.isEmpty {
            Label {
                Text(message)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.circle.fill")
            }
            .font(.footnote)
            .foregroundStyle(Color.red)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.red.opacity(scheme == .dark ? 0.14 : 0.075))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .transition(.opacity.combined(with: .move(edge: .top)))
        } else if !hint.isEmpty {
            Label(hint, systemImage: "checkmark.circle.fill")
                .font(.footnote)
                .foregroundStyle(subInk)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)
                .transition(.opacity)
        }
    }

    private var primaryButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            primaryAction()
        } label: {
            HStack(spacing: 9) {
                if busy {
                    ProgressView()
                        .tint(.white)
                        .controlSize(.small)
                }
                Text(primaryTitle)
                    .font(.headline)
            }
            .foregroundStyle(canPrimary ? Color.white : subInk)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                canPrimary
                    ? accent
                    : Color(uiColor: .tertiarySystemFill)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(HarmonyLoginPressStyle())
        .disabled(busy)
        .accessibilityHint(
            mode == .phone && !codeSent
                ? Tr("向手机号发送验证码")
                : Tr("登录星言账号")
        )
    }

    private var registerButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            showRegister = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "person.crop.circle.badge.plus")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(accent)
                    .frame(width: 24)

                Text(Tr("创建星言账号"))
                    .font(.body)
                    .foregroundStyle(ink)

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(subInk.opacity(0.7))
            }
            .padding(.horizontal, 16)
            .frame(height: 54)
            .background(groupedSurface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.primary.opacity(0.065), lineWidth: 0.7)
            }
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(HarmonyLoginPressStyle())
    }

    private var recoveryLinks: some View {
        HStack(spacing: 10) {
            Spacer(minLength: 0)
            Button(Tr("忘记密码")) {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showReset = true
            }
            Text("·").foregroundStyle(subInk.opacity(0.55))
            Button(Tr("账号解封")) {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showUnban = true
            }
            Spacer(minLength: 0)
        }
        .font(.subheadline)
        .foregroundStyle(subInk)
        .buttonStyle(.plain)
    }

    private var termsArea: some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                withAnimation(
                    reduceMotion ? nil : .easeOut(duration: 0.16)
                ) {
                    agreed.toggle()
                }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                message = ""
            } label: {
                Image(systemName: agreed ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .regular))
                    .foregroundStyle(agreed ? accent : subInk.opacity(0.7))
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("同意用户协议和隐私政策"))

            Text(.init("我已阅读并同意 [《用户协议》](terms://0) 和 [《隐私政策》](terms://1)"))
                .font(.footnote)
                .foregroundStyle(subInk)
                .tint(accent)
                .environment(\.openURL, OpenURLAction { url in
                    if url.scheme == "terms" {
                        termsKind = Int(url.host ?? "0") ?? 0
                        showTerms = true
                    }
                    return .handled
                })
                .padding(.top, 7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var busyOverlay: some View {
        ZStack {
            Color.black.opacity(scheme == .dark ? 0.28 : 0.10)
                .ignoresSafeArea()

            HStack(spacing: 12) {
                ProgressView()
                    .tint(accent)
                Text(Tr("正在进入星言…"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(ink)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 0.6)
            }
            .shadow(color: Color.black.opacity(0.16), radius: 18, y: 8)
        }
        .allowsHitTesting(true)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Tr("正在进入星言"))
    }

    private func loadBranding() {
        Task {
            guard let branding = await API.shared.branding() else { return }
            let shared = branding.harmonyLogin
            if let name = shared?.appName ?? branding.login?.appName ?? branding.appName,
               !name.isEmpty {
                brandName = name
            }
            if let subtitle = shared?.subTitle ?? branding.login?.subTitle,
               !subtitle.isEmpty {
                brandSubtitle = subtitle
            }
            if let logo = shared?.logo ?? branding.login?.logo ?? branding.logo,
               !logo.isEmpty {
                logoPath = logo
            }
        }
    }

    private func requestCode() {
        guard agreed else {
            report("请先阅读并同意用户协议和隐私政策")
            return
        }
        guard validPhone else {
            report("请输入正确的 11 位手机号")
            return
        }
        busy = true
        message = ""
        hint = ""
        Task { @MainActor in
            do {
                let developmentCode = try await API.shared.phoneCode(
                    phone: phone,
                    sliderTicket: sliderTicket
                )
                sliderTicket = ""
                codeSent = true
                startCountdown()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                if let developmentCode, !developmentCode.isEmpty {
                    code = developmentCode
                    hint = "开发环境验证码已自动填入"
                } else {
                    hint = "验证码已发送，5 分钟内有效"
                }
                focus = .code
            } catch APIError.needSlider {
                sliderTicket = ""
                sliderSeed += 1
                showSlider = true
            } catch {
                report((error as? APIError)?.errorDescription ?? "验证码没发出去")
            }
            busy = false
        }
    }

    private func primaryAction() {
        guard agreed else {
            report("请先阅读并同意用户协议和隐私政策")
            return
        }
        if mode == .phone && !codeSent {
            requestCode()
        } else {
            login()
        }
    }

    private func login() {
        guard canPrimary, !busy else {
            if !canPrimary {
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
            }
            return
        }
        busy = true
        message = ""
        focus = nil
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil,
            from: nil,
            for: nil
        )
        Task { @MainActor in
            var entered = false
            do {
                if mode == .phone {
                    guard validPhone, code.count == 6 else {
                        throw APIError.message("请输入手机号和 6 位验证码")
                    }
                    try await app.login(phone: phone, code: code)
                    UserDefaults.standard.set(phone, forKey: "chris.lastPhone")
                } else {
                    let account = user.trimmingCharacters(in: .whitespaces)
                    guard !account.isEmpty, !pass.isEmpty else {
                        throw APIError.message("账号和密码都要填")
                    }
                    try await app.login(
                        username: account,
                        password: pass,
                        sliderTicket: sliderTicket
                    )
                }
                entered = true
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            } catch APIError.needSlider {
                sliderTicket = ""
                sliderSeed += 1
                showSlider = true
            } catch {
                report((error as? APIError)?.errorDescription ?? "登录失败")
            }
            /* Keep the native handoff overlay until RootView swaps to home. */
            if !entered { busy = false }
        }
    }

    private func report(_ text: String) {
        message = text
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    private func startCountdown() {
        countdownTask?.cancel()
        countdown = 60
        countdownTask = Task { @MainActor in
            while countdown > 0, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if Task.isCancelled { return }
                countdown -= 1
            }
        }
    }
}

private struct HarmonyLoginPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

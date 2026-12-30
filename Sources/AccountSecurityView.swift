import SwiftUI

struct AccountSecurityView: View {
    @ObservedObject private var lang = LangStore.shared
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var realNameText = ""
    @State private var realNameVerified = false
    @State private var hasPay = false
    @State private var gestureOn = GestureStore.enabled
    @State private var voiceOn = VoiceLockStore.enabled
    @State private var showChangePwd = false
    @State private var showPhoneChange = false

    @State private var showSafety = false

    private var me: User? { app.me }
    private var phoneText: String {
        let p = (me?.phone ?? "").trimmingCharacters(in: .whitespaces)
        return p.isEmpty ? Tr("未绑定") : maskPhone(p)
    }
    private var usernameText: String {
        let u = (me?.username ?? "").trimmingCharacters(in: .whitespaces)
        return u.isEmpty ? "—" : u
    }

    private var enabledProtectionCount: Int {
        (realNameVerified ? 1 : 0)
            + (hasPay ? 1 : 0)
            + (gestureOn ? 1 : 0)
            + (voiceOn ? 1 : 0)
    }

    private var protectionProgress: Double {
        Double(enabledProtectionCount) / 4
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("账号与安全"), back: { dismiss() })

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 24) {
                    securityOverview

                    securitySection(
                        title: Tr("账号与登录"),
                        footer: ""
                    ) {
                        accountInfoRow(
                            title: Tr("账号"),
                            detail: "",
                            value: usernameText,
                            symbol: "person.text.rectangle.fill",
                            tint: Color(hex: 0x3478F6)
                        ) {
                            app.show(Tr("账号一年只能改一次，需要的话联系客服"))
                        }
                        rowDivider
                        accountInfoRow(
                            title: Tr("手机号"),
                            detail: "",
                            value: phoneText,
                            symbol: "iphone.gen3",
                            tint: Color(hex: 0x34C759)
                        ) {
                            showPhoneChange = true
                        }
                        rowDivider
                        NavigationLink {
                            ChangePasswordSheet()
                        } label: {
                            securityRow(
                                title: Tr("修改登录密码"),
                                detail: "",
                                symbol: "key.fill",
                                tint: Color(hex: 0xFF9F0A)
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                    }

                    securitySection(
                        title: Tr("身份与支付"),
                        footer: ""
                    ) {
                        NavigationLink {
                            RealNameView()
                        } label: {
                            securityRow(
                                title: Tr("实名认证"),
                                detail: "",
                                value: realNameText,
                                symbol: "person.crop.rectangle.badge.checkmark",
                                tint: Color(hex: 0x34C759)
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                        rowDivider
                        NavigationLink {
                            PayPasswordView()
                        } label: {
                            securityRow(
                                title: Tr("支付密码"),
                                detail: "",
                                value: hasPay ? Tr("已设置") : Tr("未设置"),
                                symbol: "creditcard.fill",
                                tint: Color(hex: 0x3478F6)
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                        rowDivider
                        accountInfoRow(
                            title: Tr("安全中心"),
                            detail: "",
                            value: "",
                            symbol: "shield.lefthalf.filled",
                            tint: Color(hex: 0x5E5CE6)
                        ) {
                            showSafety = true
                        }
                    }

                    securitySection(
                        title: Tr("应用保护"),
                        footer: ""
                    ) {
                        NavigationLink {
                            GestureSetupView()
                        } label: {
                            securityRow(
                                title: Tr("安全锁（手势密码）"),
                                detail: "",
                                value: gestureOn ? Tr("已开启") : Tr("未开启"),
                                symbol: "hand.draw.fill",
                                tint: Color(hex: 0xAF52DE)
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                        rowDivider
                        NavigationLink {
                            VoiceLockSetupView()
                        } label: {
                            securityRow(
                                title: Tr("声音锁"),
                                detail: "",
                                value: voiceOn ? Tr("已开启") : Tr("未开启"),
                                symbol: "waveform.circle.fill",
                                tint: Color(hex: 0xFF375F)
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                        rowDivider
                        NavigationLink {
                            SecurityScoreView()
                        } label: {
                            securityRow(
                                title: Tr("安全分"),
                                detail: "",
                                value: "\(enabledProtectionCount)/4",
                                symbol: "chart.bar.fill",
                                tint: Color(hex: 0x30B0C7)
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                    }

                    securitySection(
                        title: Tr("登录设备"),
                        footer: ""
                    ) {
                        NavigationLink {
                            LoginDevicesView()
                        } label: {
                            securityRow(
                                title: Tr("登录设备管理"),
                                detail: "",
                                symbol: "laptopcomputer.and.iphone",
                                tint: Color(hex: 0x3478F6)
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                        rowDivider
                        Button(role: .destructive) {
                            Task {
                                if let err = await API.shared.logoutOtherDevices() {
                                    app.show(err)
                                }
                            }
                        } label: {
                            securityRow(
                                title: Tr("退出其他设备"),
                                detail: "",
                                symbol: "rectangle.portrait.and.arrow.right",
                                tint: C.red,
                                titleColor: C.red,
                                showsChevron: false
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                    }

                    securitySection(
                        title: Tr("安全学习"),
                        footer: ""
                    ) {
                        NavigationLink {
                            SecurityAcademyView()
                        } label: {
                            securityRow(
                                title: Tr("安全学院"),
                                detail: "",
                                symbol: "graduationcap.fill",
                                tint: Color(hex: 0xFF9F0A)
                            )
                        }
                        .buttonStyle(MenuPressStyle())
                    }

                    Color.clear.frame(height: max(28, L.safeBottom + 12))
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }
        }
        .background(C.pageBg.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()

        .sheet(isPresented: $showSafety) {
            AccountSafetyCenterView().environmentObject(app)
                .presentationDetents([.fraction(0.88), .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showPhoneChange) {
            PhoneChangeSheet()
                .environmentObject(app)
        }
        .onAppear {
            refreshLocalStatus()
            Task { await refreshAccountStatus() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .chrisUIPrefsChanged)) { _ in
            refreshLocalStatus()
        }
    }

    private func refreshLocalStatus() {
        gestureOn = GestureStore.enabled
        voiceOn = VoiceLockStore.enabled
    }

    private func refreshAccountStatus() async {
        if let m = try? await API.shared.me() {
            app.me = m
        }
        let rn = await API.shared.realNameStatus()
        realNameVerified = rn.verified
        realNameText = rn.verified ? Tr("已实名") : Tr("未实名")
        hasPay = await API.shared.hasPayPassword()
        refreshLocalStatus()
    }

    private var securityOverview: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x3478F6), Color(hex: 0x2558C8)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 23, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text(Tr("账号保护"))
                        .font(systemTextFont(
                            20,
                            .semibold,
                            relativeTo: .title3
                        ))
                        .foregroundColor(C.label)
                    Text(enabledProtectionCount == 4
                         ? Tr("所有保护项均已开启")
                         : Tr("已开启") + " \(enabledProtectionCount)/4 " + Tr("项保护"))
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundColor(C.subLabel)
                }

                Spacer(minLength: 8)

                Text("\(Int(protectionProgress * 100))%")
                    .font(pfMoney(17, .semibold))
                    .foregroundColor(enabledProtectionCount == 4 ? C.green : C.link)
                    .monospacedDigit()
            }

            ProgressView(value: protectionProgress)
                .tint(enabledProtectionCount == 4 ? C.green : C.link)

        }
        .padding(18)
        .background(C.cardBg,
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(C.hairline, lineWidth: 0.7)
        }
    }

    private func securitySection<Content: View>(
        title: String,
        footer: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(systemTextFont(
                    13,
                    .semibold,
                    relativeTo: .footnote
                ))
                .foregroundColor(C.subLabel)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                content()
            }
            .background(C.cardBg,
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(C.hairline, lineWidth: 0.7)
            }

            if !footer.isEmpty {
                Text(footer)
                    .font(systemTextFont(
                        13,
                        .regular,
                        relativeTo: .footnote
                    ))
                    .foregroundColor(C.subLabel)
                    .padding(.horizontal, 4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var rowDivider: some View {
        HairLine(inset: 66)
    }

    private func accountInfoRow(
        title: String,
        detail: String,
        value: String,
        symbol: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            securityRow(
                title: title,
                detail: detail,
                value: value,
                symbol: symbol,
                tint: tint
            )
        }
        .buttonStyle(MenuPressStyle())
    }

    private func securityRow(
        title: String,
        detail: String,
        value: String = "",
        symbol: String,
        tint: Color,
        titleColor: Color = C.label,
        showsChevron: Bool = true
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 36, height: 36)
                .background(tint.opacity(0.11),
                            in: RoundedRectangle(cornerRadius: 10,
                                                 style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(systemTextFont(
                        17,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundColor(titleColor)
                    .lineLimit(1)
                if !detail.isEmpty {
                    Text(detail)
                        .font(systemTextFont(
                            15,
                            .regular,
                            relativeTo: .subheadline
                        ))
                        .foregroundColor(C.subLabel)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            if !value.isEmpty {
                Text(value)
                    .font(systemTextFont(
                        15,
                        title == Tr("账号") ? .medium : .regular,
                        relativeTo: .subheadline
                    ))
                    .tracking(title == Tr("账号") ? 0.42 : 0)
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)
                    .monospacedDigit()
            }

            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundColor(C.subLabel.opacity(0.72))
            }
        }
        .padding(.horizontal, 15)
        .frame(minHeight: 60)
        .contentShape(Rectangle())
    }
}

struct ChangePasswordSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var current = ""
    @State private var next = ""
    @State private var again = ""
    @State private var busy = false
    @State private var errorText = ""
    @State private var changeRequestId = UUID().uuidString

    var body: some View {
        List {
            Section {
                field(Tr("当前密码"), $current)
                field(Tr("新密码（至少 6 位）"), $next)
                field(Tr("再输一遍新密码"), $again)
            } footer: {
                if !errorText.isEmpty {
                    Text(errorText)
                        .foregroundStyle(.red)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("修改登录密码"))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(busy ? Tr("保存中…") : Tr("完成")) {
                    save()
                }
                .disabled(!canSave)
            }
        }
        .hidesTabBar()
    }

    private var canSave: Bool { !busy && !current.isEmpty && next.count >= 6 && next == again }

    private func field(_ title: String, _ text: Binding<String>) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .foregroundStyle(.primary)
            Spacer(minLength: 12)
            SecureField("", text: text)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.trailing)
        }
    }

    private func save() {
        guard !busy else { return }
        errorText = ""
        if next != again { errorText = Tr("两次输入的新密码不一样"); return }
        if next.count < 6 { errorText = Tr("新密码至少 6 位"); return }
        busy = true
        Task {
            do {
                try await API.shared.changePassword(
                    current: current,
                    new: next,
                    requestId: changeRequestId
                )
                // 服务端会返回新的当前设备会话令牌；立即写回本机账号，
                // 否则切号页仍保存旧令牌，要退出页面/重开 App 才恢复正常。
                app.rememberLastUser()
                busy = false
                dismiss()
                app.show(Tr("密码已修改"))
            } catch {
                let confirmed = await API.shared.passwordChangeStatus(
                    requestId: changeRequestId,
                    newPassword: next
                )
                busy = false
                if confirmed {
                    app.rememberLastUser()
                    dismiss()
                    app.show(Tr("密码已修改"))
                } else {
                    errorText = (error as? APIError)?.errorDescription ?? Tr("修改失败")
                }
            }
        }
    }
}

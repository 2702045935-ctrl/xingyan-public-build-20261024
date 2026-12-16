import SwiftUI
import UIKit

private enum SettingsVisual {
    static let blue = Color.dyn(0x3478F6, 0x4C8CFF)
    static let teal = Color.dyn(0x2FAABD, 0x43BDD1)
    static let green = Color.dyn(0x30B85B, 0x34C979)
    static let amber = Color.dyn(0xEC9622, 0xF3A83A)
    static let violet = Color.dyn(0x9A5CD6, 0xB07AE6)
    static let indigo = Color.dyn(0x5B60D8, 0x7278EB)
    static let graphite = Color.dyn(0x85858C, 0x8E8E93)
    static let lightCanvas = Color(hex: 0xF7F6F1)
}

private struct SettingsGlyph: View {
    let symbol: String
    let tint: Color
    var size: CGFloat = 29

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.43, weight: .semibold))
            .foregroundStyle(Color.white.opacity(0.97))
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: XDesign.Radius.row, style: .continuous)
                    .fill(tint)
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: XDesign.Radius.row,
                            style: .continuous
                        )
                        .stroke(Color.white.opacity(0.14), lineWidth: 0.5)
                    )
            )
            .accessibilityHidden(true)
    }
}

private struct SettingsSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(systemTextFont(13, .medium, relativeTo: .footnote))
            .foregroundStyle(C.subLabel)
            .textCase(nil)
    }
}

private enum SettingsSearchDestination {
    case profile
    case accountSecurity
    case securityAcademy
    case appearance
    case font
    case language
    case notify
    case privacy
    case selfPermission
    case teenMode
    case careMode
    case chatBackground
    case voiceChanger
    case call
    case storage
    case chatHistory
    case support
    case diagnostics
    case about
    case switchAccount
    case realName
    case payPassword
    case gestureLock
    case voiceLock
    case loginDevices
    case level
    case securityScore
}

private struct SettingsSearchEntry: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let tint: Color
    let keywords: String
    let destination: SettingsSearchDestination
}

private struct SettingsSectionSpacingModifier: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.listSectionSpacing(12)
        } else {
            content
        }
    }
}

struct AppleSettingsView: View {
    @ObservedObject private var lang = LangStore.shared
    @Environment(\.colorScheme) private var scheme
    @State private var searchText = ""
    @FocusState private var searchFocused: Bool

    private var settingsCanvas: Color {
        scheme == .dark ? Color(hex: 0x151517) : SettingsVisual.lightCanvas
    }

    private var trimmedSearchQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isSearching: Bool {
        !trimmedSearchQuery.isEmpty
    }

    var body: some View {
        List {
            if isSearching {
                Section {
                    if searchMatches.isEmpty {
                        VStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 28, weight: .regular))
                                .foregroundStyle(C.subLabel.opacity(0.72))
                            Text(Tr("没有找到"))
                                .font(systemTextFont(17, .medium, relativeTo: .body))
                                .foregroundStyle(C.label)
                            Text("「\(trimmedSearchQuery)」")
                                .font(systemTextFont(13, .regular, relativeTo: .footnote))
                                .foregroundStyle(C.subLabel)
                                .lineLimit(2)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 34)
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(searchMatches) { entry in
                            NavigationLink {
                                destinationView(entry.destination)
                            } label: {
                                SettingsIconRow(
                                    entry.title,
                                    symbol: entry.symbol,
                                    tint: entry.tint
                                )
                            }
                        }
                    }
                } header: {
                    SettingsSectionHeader(title: Tr("搜索结果"))
                }
            } else {
                Section {
                    SettingsProfileSection()
                }

                Section {
                    NavigationLink {
                        AccountSecurityView()
                    } label: {
                        SettingsIconRow(
                            Tr("账号安全"),
                            symbol: "lock.shield.fill",
                            tint: SettingsVisual.blue
                        )
                    }
                    NavigationLink {
                        SecurityAcademyView()
                    } label: {
                        SettingsIconRow(
                            Tr("安全学院"),
                            symbol: "graduationcap.fill",
                            tint: SettingsVisual.green
                        )
                    }
                } header: {
                    SettingsSectionHeader(title: Tr("账号与安全"))
                }

                Section {
                    NavigationLink {
                        AppearanceView()
                    } label: {
                        SettingsIconRow(
                            Tr("外观与显示"),
                            symbol: "circle.lefthalf.filled",
                            tint: SettingsVisual.graphite
                        )
                    }
                    NavigationLink {
                        FontSettingsView()
                    } label: {
                        SettingsIconRow(
                            Tr("字体与字号"),
                            symbol: "textformat.size",
                            tint: SettingsVisual.teal
                        )
                    }
                    NavigationLink {
                        LanguageView()
                    } label: {
                        SettingsIconRow(
                            Tr("语言与地区"),
                            symbol: "globe",
                            tint: SettingsVisual.blue
                        )
                    }
                    NavigationLink {
                        NotifyView()
                    } label: {
                        SettingsIconRow(
                            Tr("通知"),
                            symbol: "bell.badge.fill",
                            tint: SettingsVisual.amber
                        )
                    }
                } header: {
                    SettingsSectionHeader(title: Tr("通用"))
                }

                Section {
                    NavigationLink {
                        PrivacyView()
                    } label: {
                        SettingsIconRow(
                            Tr("隐私与权限"),
                            symbol: "hand.raised.fill",
                            tint: SettingsVisual.blue
                        )
                    }
                    NavigationLink {
                        SelfPermView()
                    } label: {
                        SettingsIconRow(
                            Tr("个人信息与权限"),
                            symbol: "checkmark.shield.fill",
                            tint: SettingsVisual.graphite
                        )
                    }
                    NavigationLink {
                        TeenModeView()
                    } label: {
                        SettingsIconRow(
                            Tr("未成年人模式"),
                            symbol: "umbrella.fill",
                            tint: SettingsVisual.blue
                        )
                    }
                    NavigationLink {
                        CareModeView()
                    } label: {
                        SettingsIconRow(
                            Tr("关怀模式"),
                            symbol: "textformat.size",
                            tint: SettingsVisual.green
                        )
                    }
                } header: {
                    SettingsSectionHeader(title: Tr("健康与保护"))
                }

                Section {
                    SettingsMomentsToggle()
                    NavigationLink {
                        ChatBackgroundSheet()
                    } label: {
                        SettingsIconRow(
                            Tr("聊天背景"),
                            symbol: "photo.fill",
                            tint: SettingsVisual.teal
                        )
                    }
                    NavigationLink {
                        VoiceChangerView()
                    } label: {
                        SettingsIconRow(
                            Tr("语音变声"),
                            symbol: "waveform",
                            tint: SettingsVisual.green
                        )
                    }
                    NavigationLink {
                        CallSettingsView()
                    } label: {
                        SettingsIconRow(
                            Tr("音视频通话"),
                            symbol: "phone.fill",
                            tint: SettingsVisual.green
                        )
                    }
                    NavigationLink {
                        StorageView()
                    } label: {
                        SettingsIconRow(
                            Tr("存储空间"),
                            symbol: "internaldrive.fill",
                            tint: SettingsVisual.graphite
                        )
                    }
                    NavigationLink {
                        ChatHistoryView()
                    } label: {
                        SettingsIconRow(
                            Tr("同步助手"),
                            symbol: "arrow.triangle.2.circlepath",
                            tint: SettingsVisual.teal
                        )
                    }
                } header: {
                    SettingsSectionHeader(title: Tr("聊天与通话"))
                }

                Section {
                    NavigationLink {
                        SupportView()
                    } label: {
                        SettingsIconRow(
                            Tr("帮助与反馈"),
                            symbol: "questionmark.circle.fill",
                            tint: SettingsVisual.blue
                        )
                    }
                    NavigationLink {
                        DiagView()
                    } label: {
                        SettingsIconRow(
                            Tr("诊断工具"),
                            symbol: "stethoscope",
                            tint: SettingsVisual.violet
                        )
                    }
                    NavigationLink {
                        AboutView()
                    } label: {
                        SettingsIconRow(
                            Tr("关于星言"),
                            symbol: "info.circle.fill",
                            tint: SettingsVisual.graphite,
                            value: AppInfo.build
                        )
                    }
                } header: {
                    SettingsSectionHeader(title: Tr("支持"))
                }

                SettingsAdminSection()
                SettingsAccountFooter()
            }
        }
        .listStyle(.insetGrouped)
        .environment(\.defaultMinListRowHeight, XDesign.Hit.minimum)
        .modifier(SettingsSectionSpacingModifier())
        .scrollContentBackground(.hidden)
        .background(settingsCanvas.ignoresSafeArea())
        .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 50)
        }
        .overlay(alignment: .top) {
            settingsSearchBar
                .padding(.horizontal, 14)
                .padding(.top, 7)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: 14)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(Tr("设置"))
        .navigationBarTitleDisplayMode(.large)
        .toolbarBackground(settingsCanvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .hidesTabBar()
    }

    private var settingsSearchBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(C.searchIcon)

                TextField(Tr("搜索设置"), text: $searchText)
                    .font(systemTextFont(15, .regular, relativeTo: .body))
                    .foregroundStyle(C.label)
                    .focused($searchFocused)
                    .submitLabel(.search)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onSubmit { searchFocused = false }

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(C.searchIcon2)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("清除"))
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Capsule(style: .continuous)),
                    interactive: false,
                    showsEdge: true,
                    clear: false,
                    tint: nil,
                    veilStrength: 0.10
                )
            }

            if searchFocused {
                Button {
                    searchText = ""
                    searchFocused = false
                } label: {
                    Text(Tr("取消"))
                        .font(systemTextFont(15, .regular, relativeTo: .body))
                        .foregroundStyle(C.label)
                }
                .buttonStyle(.plain)
                .transition(
                    .move(edge: .trailing).combined(with: .opacity)
                )
            }
        }
        .animation(
            .easeOut(duration: XDesign.Motion.control),
            value: searchFocused
        )
    }

    private var searchEntries: [SettingsSearchEntry] {
        let entries: [SettingsSearchEntry] = [
            .init(
                id: "profile",
                title: Tr("个人资料"),
                symbol: "person.crop.circle.fill",
                tint: SettingsVisual.blue,
                keywords: "个人资料 头像 昵称 名字 profile avatar nickname name",
                destination: .profile
            ),
            .init(
                id: "account",
                title: Tr("账号安全"),
                symbol: "lock.shield.fill",
                tint: SettingsVisual.blue,
                keywords: "账号安全 手机号 实名 支付密码 安全锁 声音锁 登录设备 account security phone real name password device",
                destination: .accountSecurity
            ),
            .init(
                id: "academy",
                title: Tr("安全学院"),
                symbol: "graduationcap.fill",
                tint: SettingsVisual.green,
                keywords: "安全学院 防骗 安全知识 security academy",
                destination: .securityAcademy
            ),
            .init(
                id: "appearance",
                title: Tr("外观与显示"),
                symbol: "circle.lefthalf.filled",
                tint: SettingsVisual.graphite,
                keywords: "外观 显示 深色 浅色 主题 appearance display dark light theme",
                destination: .appearance
            ),
            .init(
                id: "font",
                title: Tr("字体与字号"),
                symbol: "textformat.size",
                tint: SettingsVisual.teal,
                keywords: "字体 字号 大小 文字 font size text",
                destination: .font
            ),
            .init(
                id: "language",
                title: Tr("语言与地区"),
                symbol: "globe",
                tint: SettingsVisual.blue,
                keywords: "语言 地区 英文 俄文 language region english russian",
                destination: .language
            ),
            .init(
                id: "notify",
                title: Tr("通知"),
                symbol: "bell.badge.fill",
                tint: SettingsVisual.amber,
                keywords: "通知 消息提醒 声音 震动 notifications alerts",
                destination: .notify
            ),
            .init(
                id: "privacy",
                title: Tr("隐私与权限"),
                symbol: "hand.raised.fill",
                tint: SettingsVisual.blue,
                keywords: "隐私 权限 系统权限 privacy permission",
                destination: .privacy
            ),
            .init(
                id: "self-permission",
                title: Tr("个人信息与权限"),
                symbol: "checkmark.shield.fill",
                tint: SettingsVisual.graphite,
                keywords: "个人信息 授权 权限 相册 相机 麦克风 位置 self permission camera microphone",
                destination: .selfPermission
            ),
            .init(
                id: "teen",
                title: Tr("未成年人模式"),
                symbol: "umbrella.fill",
                tint: SettingsVisual.blue,
                keywords: "未成年人 青少年 防沉迷 teen minor parental",
                destination: .teenMode
            ),
            .init(
                id: "care",
                title: Tr("关怀模式"),
                symbol: "textformat.size",
                tint: SettingsVisual.green,
                keywords: "关怀 大字 老年人 放大 care accessibility",
                destination: .careMode
            ),
            .init(
                id: "chat-bg",
                title: Tr("聊天背景"),
                symbol: "photo.fill",
                tint: SettingsVisual.teal,
                keywords: "聊天背景 壁纸 背景 chat background wallpaper",
                destination: .chatBackground
            ),
            .init(
                id: "voice-changer",
                title: Tr("语音变声"),
                symbol: "waveform",
                tint: SettingsVisual.green,
                keywords: "语音 变声 声音 voice changer",
                destination: .voiceChanger
            ),
            .init(
                id: "call",
                title: Tr("音视频通话"),
                symbol: "phone.fill",
                tint: SettingsVisual.green,
                keywords: "音视频 通话 视频通话 语音通话 call video call",
                destination: .call
            ),
            .init(
                id: "storage",
                title: Tr("存储空间"),
                symbol: "internaldrive.fill",
                tint: SettingsVisual.graphite,
                keywords: "存储 空间 清理 storage cache",
                destination: .storage
            ),
            .init(
                id: "chat-history",
                title: Tr("同步助手"),
                symbol: "arrow.triangle.2.circlepath",
                tint: SettingsVisual.teal,
                keywords: "同步助手 聊天记录 聊天记录管理 备份 sync backup chat history",
                destination: .chatHistory
            ),
            .init(
                id: "support",
                title: Tr("帮助与反馈"),
                symbol: "questionmark.circle.fill",
                tint: SettingsVisual.blue,
                keywords: "帮助 反馈 客服 建议 support help feedback",
                destination: .support
            ),
            .init(
                id: "diagnostics",
                title: Tr("诊断工具"),
                symbol: "stethoscope",
                tint: SettingsVisual.violet,
                keywords: "诊断 工具 日志 diagnostics debug",
                destination: .diagnostics
            ),
            .init(
                id: "about",
                title: Tr("关于星言"),
                symbol: "info.circle.fill",
                tint: SettingsVisual.graphite,
                keywords: "关于 星言 版本 更新 about version update",
                destination: .about
            ),
            .init(
                id: "switch-account",
                title: Tr("切换账号"),
                symbol: "arrow.triangle.2.circlepath",
                tint: SettingsVisual.blue,
                keywords: "切换账号 账号切换 account switch",
                destination: .switchAccount
            ),
            .init(
                id: "real-name",
                title: Tr("实名认证"),
                symbol: "person.fill",
                tint: SettingsVisual.green,
                keywords: "实名 认证 身份证 real name verification",
                destination: .realName
            ),
            .init(
                id: "pay-password",
                title: Tr("支付密码"),
                symbol: "key.fill",
                tint: SettingsVisual.amber,
                keywords: "支付 密码 星言支付 钱包 payment password pay",
                destination: .payPassword
            ),
            .init(
                id: "gesture",
                title: Tr("安全锁（手势密码）"),
                symbol: "hand.tap.fill",
                tint: SettingsVisual.blue,
                keywords: "安全锁 手势密码 手势 lock gesture",
                destination: .gestureLock
            ),
            .init(
                id: "voice-lock",
                title: Tr("声音锁"),
                symbol: "waveform",
                tint: SettingsVisual.violet,
                keywords: "声音锁 声纹 voice lock",
                destination: .voiceLock
            ),
            .init(
                id: "devices",
                title: Tr("登录设备管理"),
                symbol: "laptopcomputer.and.iphone",
                tint: SettingsVisual.graphite,
                keywords: "登录设备 设备管理 登录设备管理 devices login",
                destination: .loginDevices
            ),
            .init(
                id: "level",
                title: Tr("我的等级"),
                symbol: "star.circle.fill",
                tint: SettingsVisual.amber,
                keywords: "等级 成长 活跃度 level",
                destination: .level
            ),
            .init(
                id: "security-score",
                title: Tr("安全分"),
                symbol: "shield.fill",
                tint: SettingsVisual.green,
                keywords: "安全分 评分 security score",
                destination: .securityScore
            )
        ]
        return UIConfig.num("growthShow", 1) > 0
            ? entries
            : entries.filter { $0.id != "level" }
    }

    private var searchMatches: [SettingsSearchEntry] {
        let query = trimmedSearchQuery.lowercased()
        guard !query.isEmpty else { return [] }
        let scored = searchEntries.compactMap {
            entry -> (entry: SettingsSearchEntry, score: Int)? in
            let title = entry.title.lowercased()
            if title == query {
                return (entry, 0)
            }
            if title.hasPrefix(query) {
                return (entry, 1)
            }
            if title.contains(query) {
                return (entry, 2)
            }
            if entry.keywords.lowercased().contains(query) {
                return (entry, 3)
            }
            return nil
        }
        return scored.sorted {
            if $0.score != $1.score { return $0.score < $1.score }
            return $0.entry.title < $1.entry.title
        }.map { $0.entry }
    }

    @ViewBuilder
    private func destinationView(
        _ destination: SettingsSearchDestination
    ) -> some View {
        switch destination {
        case .profile:
            ProfileEditView()
        case .accountSecurity:
            AccountSecurityView()
        case .securityAcademy:
            SecurityAcademyView()
        case .appearance:
            AppearanceView()
        case .font:
            FontSettingsView()
        case .language:
            LanguageView()
        case .notify:
            NotifyView()
        case .privacy:
            PrivacyView()
        case .selfPermission:
            SelfPermView()
        case .teenMode:
            TeenModeView()
        case .careMode:
            CareModeView()
        case .chatBackground:
            ChatBackgroundSheet()
        case .voiceChanger:
            VoiceChangerView()
        case .call:
            CallSettingsView()
        case .storage:
            StorageView()
        case .chatHistory:
            ChatHistoryView()
        case .support:
            SupportView()
        case .diagnostics:
            DiagView()
        case .about:
            AboutView()
        case .switchAccount:
            SwitchAccountView()
        case .realName:
            RealNameView()
        case .payPassword:
            PayPasswordView()
        case .gestureLock:
            GestureSetupView()
        case .voiceLock:
            VoiceLockSetupView()
        case .loginDevices:
            LoginDevicesView()
        case .level:
            MyLevelView()
        case .securityScore:
            SecurityScoreView()
        }
    }
}

private struct SettingsIconRow: View {
    let title: String
    let symbol: String
    let tint: Color
    var value: String = ""
    var showsDisclosure = false

    init(
        _ title: String,
        symbol: String,
        tint: Color,
        value: String = "",
        showsDisclosure: Bool = false
    ) {
        self.title = title
        self.symbol = symbol
        self.tint = tint
        self.value = value
        self.showsDisclosure = showsDisclosure
    }

    var body: some View {
        HStack(spacing: 12) {
            SettingsGlyph(symbol: symbol, tint: tint)

            Text(title)
                .font(systemTextFont(17, .regular, relativeTo: .body))
                .foregroundStyle(C.label)
                .lineLimit(1)

            Spacer(minLength: 8)

            if !value.isEmpty {
                Text(value)
                    .font(systemTextFont(15, .regular, relativeTo: .body))
                    .foregroundStyle(C.subLabel.opacity(0.92))
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .monospacedDigit()
            }

            if showsDisclosure {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.56))
            }
        }
        .frame(minHeight: XDesign.Hit.minimum)
        .contentShape(Rectangle())
        .alignmentGuide(.listRowSeparatorLeading) { _ in 41 }
    }
}

private struct SettingsProfileSection: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.colorScheme) private var scheme
    @State private var showQR = false

    private var identityText: String {
        let username = (app.me?.username ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !username.isEmpty { return username }
        let phone = (app.me?.phone ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !phone.isEmpty { return maskPhone(phone) }
        return Tr("管理账号与安全")
    }

    var body: some View {
        Group {
            NavigationLink {
                ProfileEditView()
            } label: {
                HStack(spacing: 13) {
                    Avatar(
                        path: app.me?.avatarPath ?? "",
                        size: 56,
                        radius: 28
                    )
                    .overlay {
                        Circle().stroke(
                            scheme == .dark
                                ? Color.white.opacity(0.10)
                                : Color.black.opacity(0.06),
                            lineWidth: 0.5
                        )
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .center, spacing: 6) {
                            Text(app.me?.name ?? Tr("星言用户"))
                                .nicknameStyle(.identity)
                                .foregroundStyle(C.label)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)

                            MemberBadge(
                                tier: app.me?.memberTier,
                                short: app.me?.memberShort,
                                color: app.me?.memberColor,
                                color2: app.me?.memberColor2,
                                height: 13
                            )
                            .fixedSize()
                        }

                        HStack(spacing: 6) {
                            Text("XINGYAN ID")
                                .font(.system(
                                    size: 9.5,
                                    weight: .semibold,
                                    design: .monospaced
                                ))
                                .tracking(0.8)
                                .foregroundStyle(.tertiary)

                            Circle()
                                .fill(C.subLabel.opacity(0.36))
                                .frame(width: 2.5, height: 2.5)

                            Text(identityText)
                                .font(systemTextFont(
                                    12.5,
                                    .medium,
                                    relativeTo: .footnote
                                ))
                                .tracking(0.25)
                                .foregroundStyle(C.subLabel)
                                .lineLimit(1)
                                .minimumScaleFactor(0.82)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(.vertical, 5)
                .contentShape(Rectangle())
                .alignmentGuide(.listRowSeparatorLeading) { _ in 69 }
            }
            .listRowInsets(
                EdgeInsets(top: 2, leading: 16, bottom: 2, trailing: 16)
            )

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showQR = true
            } label: {
                SettingsIconRow(
                    Tr("我的二维码"),
                    symbol: "qrcode",
                    tint: SettingsVisual.blue,
                    showsDisclosure: true
                )
            }
            .buttonStyle(MenuPressStyle())
        }
        .sheet(isPresented: $showQR) {
            NavigationStack {
                MyQRView()
                    .environmentObject(app)
            }
        }
    }
}

private struct SettingsMomentsToggle: View {
    @EnvironmentObject private var app: AppState
    @State private var momentsOn = MomentsPref.isOn

    var body: some View {
        Toggle(isOn: Binding(
            get: { momentsOn },
            set: { value in
                guard value != momentsOn else { return }
                UISelectionFeedbackGenerator().selectionChanged()
                momentsOn = value
                MomentsPref.set(value)
                app.show(value ? Tr("朋友圈已开启") : Tr("朋友圈已关闭"))
            }
        )) {
            HStack(spacing: 12) {
                SettingsGlyph(
                    symbol: "photo.on.rectangle.angled",
                    tint: SettingsVisual.green
                )
                Text(Tr("朋友圈"))
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundStyle(C.label)
                    .lineLimit(1)
            }
        }
        .tint(C.green)
        .alignmentGuide(.listRowSeparatorLeading) { _ in 41 }
        .onAppear { sync() }
        .onReceive(
            NotificationCenter.default.publisher(for: .chrisUIPrefsChanged)
        ) { _ in
            sync()
        }
    }

    private func sync() {
        let next = MomentsPref.isOn
        guard next != momentsOn else { return }
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            momentsOn = next
        }
    }
}

private struct SettingsAdminSection: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        if app.me?.ops == true {
            Section {
                NavigationLink {
                    LaunchCoverSettingsView()
                } label: {
                    SettingsIconRow(
                        Tr("启动页封面"),
                        symbol: "rectangle.inset.filled.and.person.filled",
                        tint: SettingsVisual.blue
                    )
                }
                NavigationLink {
                    UserManageView()
                } label: {
                    SettingsIconRow(
                        Tr("用户管理"),
                        symbol: "person.2.badge.gearshape.fill",
                        tint: SettingsVisual.indigo
                    )
                }
                NavigationLink {
                    FaceReviewView()
                } label: {
                    SettingsIconRow(
                        Tr("人脸比对"),
                        symbol: "face.smiling",
                        tint: SettingsVisual.green
                    )
                }
            } header: {
                SettingsSectionHeader(title: Tr("管理"))
            }
        }
    }
}

private struct SettingsAccountFooter: View {
    @EnvironmentObject private var app: AppState
    @State private var busy = false

    var body: some View {
        Group {
            Section {
                NavigationLink {
                    SwitchAccountView()
                } label: {
                    SettingsIconRow(
                        Tr("切换账号"),
                        symbol: "arrow.triangle.2.circlepath",
                        tint: SettingsVisual.blue
                    )
                }
            }

            Section {
                Button(role: .destructive) {
                    busy = true
                    Task {
                        await app.logout()
                        busy = false
                    }
                } label: {
                    HStack(spacing: 8) {
                        Spacer()
                        if busy {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Text(Tr("退出登录"))
                                .font(systemTextFont(17, .regular, relativeTo: .body))
                                .foregroundStyle(C.red)
                        }
                        Spacer()
                    }
                    .frame(minHeight: XDesign.Hit.minimum)
                    .contentShape(Rectangle())
                }
                .disabled(busy)
            }
        }
    }
}

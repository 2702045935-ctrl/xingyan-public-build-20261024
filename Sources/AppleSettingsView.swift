import SwiftUI
import UIKit

struct AppleSettingsView: View {
    @ObservedObject private var lang = LangStore.shared

    var body: some View {
        List {
            Section {
                SettingsProfileSection()
            }

            Section(header: Text(Tr("账号与安全"))) {
                NavigationLink {
                    AccountSecurityView()
                } label: {
                    SettingsIconRow(Tr("账号安全"), symbol: "lock.shield.fill",
                                    color: .blue)
                }
                NavigationLink {
                    SecurityAcademyView()
                } label: {
                    SettingsIconRow(Tr("安全学院"), symbol: "graduationcap.fill",
                                    color: .green)
                }
            }

            Section(header: Text(Tr("通用"))) {
                NavigationLink {
                    AppearanceView()
                } label: {
                    SettingsIconRow(Tr("外观与显示"),
                                    symbol: "circle.lefthalf.filled",
                                    color: .gray)
                }
                FestivalWinterThemeToggle()
                NavigationLink {
                    FontSettingsView()
                } label: {
                    SettingsIconRow(Tr("字体与字号"), symbol: "textformat.size",
                                    color: C.green)
                }
                NavigationLink {
                    LanguageView()
                } label: {
                    SettingsIconRow(Tr("语言与地区"), symbol: "globe",
                                    color: .blue)
                }
                NavigationLink {
                    NotifyView()
                } label: {
                    SettingsIconRow(Tr("通知"), symbol: "bell.badge.fill",
                                    color: Color(.systemBlue))
                }
                NavigationLink {
                    PrivacyView()
                } label: {
                    SettingsIconRow(Tr("隐私与权限"), symbol: "hand.raised.fill",
                                    color: .blue)
                }
            }

            Section {
                SettingsMomentsToggle()
                SettingsOfficialPinnedToggle()
                NavigationLink {
                    VoiceChangerView()
                } label: {
                    SettingsIconRow(Tr("语音变声"), symbol: "waveform",
                                    color: C.green)
                }
                NavigationLink {
                    CallSettingsView()
                } label: {
                    SettingsIconRow(Tr("音视频通话"), symbol: "phone.fill",
                                    color: .green)
                }
                NavigationLink {
                    ChatBackgroundSheet()
                } label: {
                    SettingsIconRow(Tr("聊天背景"), symbol: "photo.fill",
                                    color: .cyan)
                }
                NavigationLink {
                    StorageView()
                } label: {
                    SettingsIconRow(Tr("存储空间"), symbol: "internaldrive.fill",
                                    color: .gray)
                }
                NavigationLink {
                    ChatHistoryView()
                } label: {
                    SettingsIconRow(Tr("同步助手"),
                                    symbol: "arrow.triangle.2.circlepath",
                                    color: .green)
                }
            } header: {
                Text(Tr("聊天与通话"))
            } footer: {
                Text(Tr("关闭会话页官方置顶后，订阅号、天气与支付入口会从顶部收起，公众号页面仍保留。"))
            }

            Section(header: Text(Tr("健康与保护"))) {
                NavigationLink {
                    TeenModeView()
                } label: {
                    SettingsIconRow(Tr("未成年人模式"), symbol: "umbrella.fill",
                                    color: .blue)
                }
                NavigationLink {
                    CareModeView()
                } label: {
                    SettingsIconRow(Tr("关怀模式"), symbol: "textformat.size",
                                    color: C.green)
                }
                NavigationLink {
                    SelfPermView()
                } label: {
                    SettingsIconRow(Tr("个人信息与权限"),
                                    symbol: "checkmark.shield.fill",
                                    color: .gray)
                }
            }

            Section(header: Text(Tr("支持"))) {
                NavigationLink {
                    SupportView()
                } label: {
                    SettingsIconRow(Tr("帮助与反馈"),
                                    symbol: "questionmark.circle.fill",
                                    color: .blue)
                }
                NavigationLink {
                    DiagView()
                } label: {
                    SettingsIconRow(Tr("诊断工具"), symbol: "stethoscope",
                                    color: .purple)
                }
                NavigationLink {
                    AboutView()
                } label: {
                    HStack {
                        SettingsIconRow(Tr("关于星言"),
                                        symbol: "info.circle.fill",
                                        color: .gray)
                        Spacer()
                        Text(AppInfo.build)
                            .font(pfStyled(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            SettingsAdminSection()
            SettingsAccountFooter()
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("设置"))
        .navigationBarTitleDisplayMode(.large)
        .hidesTabBar()
    }
}

private struct SettingsIconRow: View {
    let title: String
    let symbol: String
    let color: Color

    init(_ title: String, symbol: String, color: Color) {
        self.title = title
        self.symbol = symbol
        self.color = color
    }

    var body: some View {
        Label {
            Text(title)
                .foregroundStyle(.primary)
        } icon: {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(color)
                )
        }
    }
}

private struct SettingsProfileSection: View {
    @EnvironmentObject private var app: AppState
    @State private var showQR = false

    private var accountSubtitle: String {
        let phone = (app.me?.phone ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !phone.isEmpty { return maskPhone(phone) }
        let username = app.me?.username ?? ""
        return username.isEmpty ? Tr("管理账号与安全") : username
    }

    var body: some View {
        Group {
            NavigationLink {
                ProfileEditView()
            } label: {
                HStack(spacing: 13) {
                    Avatar(path: app.me?.avatarPath ?? "", size: 54, radius: 17)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(app.me?.name ?? Tr("星言用户"))
                            .nicknameStyle(.identity)
                            .foregroundStyle(.primary)
                        Text(accountSubtitle)
                            .font(pfStyled(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            Button {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                showQR = true
            } label: {
                SettingsIconRow(Tr("我的二维码"), symbol: "qrcode",
                                color: .blue)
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
            Label(Tr("朋友圈"), systemImage: "photo.on.rectangle.angled")
        }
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

private struct SettingsOfficialPinnedToggle: View {
    @EnvironmentObject private var app: AppState
    @ObservedObject private var officialAccounts = OfficialAccountStore.shared

    var body: some View {
        Toggle(isOn: Binding(
            get: { officialAccounts.builtInPinnedVisible },
            set: { value in
                guard value != officialAccounts.builtInPinnedVisible else { return }
                UISelectionFeedbackGenerator().selectionChanged()
                officialAccounts.setBuiltInPinnedVisible(value)
                app.show(value ? Tr("会话页官方置顶已开启")
                               : Tr("会话页官方置顶已关闭"))
            }
        )) {
            Label(Tr("会话页官方置顶"), systemImage: "pin.fill")
        }
    }
}

private struct SettingsAdminSection: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        if app.me?.ops == true {
            Section(header: Text(Tr("管理"))) {
                NavigationLink {
                    LaunchCoverSettingsView()
                } label: {
                    SettingsIconRow(
                        Tr("启动页封面"),
                        symbol: "rectangle.inset.filled.and.person.filled",
                        color: .blue
                    )
                }
                NavigationLink {
                    UserManageView()
                } label: {
                    SettingsIconRow(
                        Tr("用户管理"),
                        symbol: "person.2.badge.gearshape.fill",
                        color: .indigo
                    )
                }
                NavigationLink {
                    FaceReviewView()
                } label: {
                    SettingsIconRow(Tr("人脸比对"), symbol: "face.smiling",
                                    color: C.green)
                }
            }
        }
    }
}

private struct SettingsAccountFooter: View {
    @EnvironmentObject private var app: AppState
    @State private var busy = false

    var body: some View {
        Section {
            NavigationLink {
                SwitchAccountView()
            } label: {
                SettingsIconRow(Tr("切换账号"),
                                symbol: "arrow.triangle.2.circlepath",
                                color: .blue)
            }

            Button(role: .destructive) {
                busy = true
                Task {
                    await app.logout()
                    busy = false
                }
            } label: {
                HStack {
                    Spacer()
                    if busy {
                        ProgressView()
                    } else {
                        Text(Tr("退出登录"))
                    }
                    Spacer()
                }
            }
            .disabled(busy)
        }
    }
}

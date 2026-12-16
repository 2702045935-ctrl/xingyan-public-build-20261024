import SwiftUI
import UIKit

private enum SettingsVisual {
    static let blue = Color(hex: 0x3478F6)
    static let teal = Color(hex: 0x30B0C7)
    static let green = Color(hex: 0x30B85B)
    static let amber = Color(hex: 0xF09A23)
    static let violet = Color(hex: 0xA55BD6)
    static let indigo = Color(hex: 0x5C61D9)
    static let graphite = Color(hex: 0x85858C)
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
            .font(systemTextFont(13, .semibold, relativeTo: .footnote))
            .foregroundStyle(C.subLabel)
            .textCase(nil)
    }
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

    private var settingsCanvas: Color {
        scheme == .dark ? Color(hex: 0x151517) : C.luminousCanvas
    }

    var body: some View {
        List {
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
        .listStyle(.insetGrouped)
        .environment(\.defaultMinListRowHeight, XDesign.Hit.minimum)
        .modifier(SettingsSectionSpacingModifier())
        .scrollContentBackground(.hidden)
        .background(settingsCanvas.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Color.clear.frame(height: 14)
        }
        .navigationTitle(Tr("设置"))
        .navigationBarTitleDisplayMode(.large)
        .hidesTabBar()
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
                    .font(systemTextFont(12, .medium, relativeTo: .caption1))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .monospacedDigit()
            }

            if showsDisclosure {
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.62))
            }
        }
        .frame(minHeight: XDesign.Hit.minimum)
        .contentShape(Rectangle())
    }
}

private struct SettingsProfileSection: View {
    @EnvironmentObject private var app: AppState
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
                        radius: 17
                    )

                    VStack(alignment: .leading, spacing: 4) {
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

                            Rectangle()
                                .fill(Color.primary.opacity(0.10))
                                .frame(width: 12, height: 0.5)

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
                .padding(.vertical, 7)
                .contentShape(Rectangle())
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
                                .font(systemTextFont(17, .medium, relativeTo: .body))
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

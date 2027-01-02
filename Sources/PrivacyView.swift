import SwiftUI

struct PrivacyView: View {
    @ObservedObject private var lang = LangStore.shared
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = PrivacySettingsStore()
    @State private var showRange = false

    var body: some View {
        Group {
            switch store.loadState {
            case .idle, .loading:
                loadingState
            case .failed(let message):
                loadFailureState(message)
            case .ready:
                privacySettingsList
            }
        }
        .navigationTitle(Tr("隐私"))
        .hidesTabBar()
        .task { await store.loadIfNeeded() }
        .confirmationDialog(Tr("朋友圈可见范围"), isPresented: $showRange, titleVisibility: .visible) {
            Button(Tr("最近三天")) {
                Task { await store.setMomentsRange("3d") }
            }
            Button(Tr("最近半年")) {
                Task { await store.setMomentsRange("6m") }
            }
            Button(Tr("全部")) {
                Task { await store.setMomentsRange("all") }
            }
            Button(Tr("取消"), role: .cancel) { }
        }
    }

    private var loadingState: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(Tr("正在读取隐私设置…"))
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(C.pageBg.ignoresSafeArea())
    }

    private func loadFailureState(_ message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.arrow.triangle.2.circlepath")
                .font(.system(size: 30, weight: .medium))
                .foregroundStyle(.secondary)
            Text(UiLanguageText(message))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button(Tr("重试")) {
                Task { await store.load() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(C.pageBg.ignoresSafeArea())
    }

    private var privacySettingsList: some View {
        List {
            Section {
                row(
                    Tr("加我为朋友时需要验证"),
                    value: privacyBool("needVerify"),
                    key: "needVerify"
                )
                row(
                    Tr("允许陌生人查看朋友圈"),
                    value: privacyBool("strangerMoments"),
                    key: "strangerMoments"
                )
                Button {
                    showRange = true
                } label: {
                    HStack {
                        Text(Tr("朋友圈可见范围"))
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(rangeLabel)
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .disabled(!store.controlsEnabled)
            } footer: {
                settingsStatusFooter
            }

            Section(
                header: Text(Tr("添加我的方式")),
                footer: Text(Tr("关掉之后，别人就不能用这个方式找到你、加你好友。"))
            ) {
                row(Tr("账号"), value: privacyBool("addByWx"), key: "addByWx")
                row(Tr("手机号"), value: privacyBool("addByPhone"), key: "addByPhone")
                row(Tr("群聊"), value: privacyBool("addByGroup"), key: "addByGroup")
                row(Tr("二维码"), value: privacyBool("addByQR"), key: "addByQR")
            }

            Section(header: Text(Tr("朋友权限"))) {
                NavigationLink {
                    FriendBlocklistView()
                } label: {
                    HStack {
                        Text(Tr("通讯录黑名单"))
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
            }
        }
        .listStyle(.insetGrouped)
        .disabled(store.isSaving)
    }

    @ViewBuilder
    private var settingsStatusFooter: some View {
        VStack(alignment: .leading, spacing: 4) {
            if store.isSaving {
                HStack(spacing: 6) {
                    ProgressView()
                        .controlSize(.mini)
                    Text(Tr("正在保存…"))
                }
                .foregroundStyle(.secondary)
            }
            if let error = store.saveError {
                Text(UiLanguageText(error))
                    .foregroundStyle(Color(hex: 0xFF453A))
            }
        }
    }

    private var rangeLabel: String {
        switch store.settings.momentsRange {
        case "3d": return Tr("最近三天")
        case "6m": return Tr("最近半年")
        default: return Tr("全部")
        }
    }

    private func privacyBool(_ key: String) -> Bool {
        switch key {
        case "needVerify": return store.settings.needVerify
        case "strangerMoments": return store.settings.strangerMoments
        case "addByWx": return store.settings.addByWx
        case "addByPhone": return store.settings.addByPhone
        case "addByGroup": return store.settings.addByGroup
        case "addByQR": return store.settings.addByQR
        default: return false
        }
    }

    private func row(
        _ title: String,
        value: Bool,
        key: String
    ) -> some View {
        Toggle(title, isOn: Binding(
            get: { privacyBool(key) },
            set: { next in
                guard next != value else { return }
                Task { await store.setBool(key, value: next) }
            }
        ))
        .disabled(!store.controlsEnabled)
    }
}

struct FriendBlocklistView: View {
    @EnvironmentObject private var app: AppState
    @State private var users: [User] = []
    @State private var loading = true
    @State private var loadFailed = false
    @State private var working: Set<String> = []
    @State private var pendingUnblock: User?

    var body: some View {
        List {
            if loading {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else if loadFailed {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.arrow.triangle.2.circlepath")
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(.secondary)
                    Text(Tr("打不开"))
                        .foregroundStyle(.secondary)
                    Button(Tr("重试")) {
                        Task { await load() }
                    }
                    .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity, minHeight: 160)
            } else if users.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "hand.raised.slash")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(.secondary)
                    Text(Tr("黑名单是空的"))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 160)
            } else {
                ForEach(users) { user in
                    HStack(spacing: 12) {
                        Avatar(path: user.avatarPath, size: 44,
                               radius: 22, circle: true)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(user.name)
                                    .nicknameStyle(.contact)
                                UnreadDot(size: 7, border: C.cardBg)
                                    .accessibilityHidden(true)
                            }
                            if let username = user.username, !username.isEmpty {
                                Text(Tr("星言号") + "：" + username)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 8)
                        Button {
                            pendingUnblock = user
                        } label: {
                            Text(working.contains(user.id) ? Tr("处理中") : Tr("移出黑名单"))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Color(uiColor: .systemBlue))
                        }
                        .buttonStyle(.borderless)
                        .disabled(working.contains(user.id))
                    }
                    .padding(.vertical, 3)
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("通讯录黑名单"))
        .hidesTabBar()
        .task { await load() }
        .confirmationDialog(
            Tr("移出黑名单？"),
            isPresented: Binding(
                get: { pendingUnblock != nil },
                set: { if !$0 { pendingUnblock = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(Tr("移出黑名单")) {
                guard let user = pendingUnblock else { return }
                pendingUnblock = nil
                unblock(user)
            }
            Button(Tr("取消"), role: .cancel) {
                pendingUnblock = nil
            }
        } message: {
            Text(Tr("移出后对方可以继续给你发消息。"))
        }
    }

    private func load() async {
        loading = true
        loadFailed = false
        do {
            users = try await API.shared.blockedUsers()
        } catch {
            loadFailed = true
        }
        loading = false
    }

    private func unblock(_ user: User) {
        guard !working.contains(user.id) else { return }
        working.insert(user.id)
        Task {
            if await API.shared.setFriendMeta(userId: user.id, block: false) {
                app.applyFriendBlocked(userId: user.id, blocked: false)
                users.removeAll { $0.id == user.id }
                await app.loadContacts()
                await app.loadChats()
                app.show(Tr("已移出黑名单"), tone: .success)
            } else {
                app.show(Tr("没保存上，再试一次"))
            }
            working.remove(user.id)
        }
    }
}

struct NotifyView: View {
    @ObservedObject private var lang = LangStore.shared
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var n = NotifySettings()
    @State private var muteOn = false
    @ObservedObject private var push = PushCenter.shared

    private var sysText: String {
        if !push.authorized { return Tr("已关闭") }
        if push.provisional { return Tr("静默通知") }
        return push.bannerAllowed ? Tr("已开启") : Tr("仅在通知中心")
    }

    var body: some View {
        List {
            Section {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "bell.badge.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(!push.authorized
                                             ? Color.secondary
                                             : (push.bannerAllowed ? C.green : .orange))
                            .frame(width: 28, height: 28)
                        Text(Tr("通知权限"))
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(sysText)
                            .foregroundStyle(!push.authorized || !push.bannerAllowed
                                             ? Color.orange : Color.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
            } header: {
                Text(Tr("系统"))
            } footer: {
                Text(Tr("通知权限由 iOS 管理。关闭后，App 在后台无法提醒你。"))
            }

            Section {
                row(Tr("接收新消息通知"), $n.on, "on")
                row(Tr("声音"), $n.sound, "sound")
                row(Tr("触感"), $n.vibrate, "vibrate")
                row(Tr("显示消息预览"), $n.showDetail, "showDetail")
            } header: {
                Text(Tr("提醒方式"))
            } footer: {
                Text(!push.authorized
                     ? Tr("系统通知还没开：点上面的“通知权限”去 iOS 设置里允许通知。")
                     : (push.provisional
                        ? Tr("当前是静默授权：通知会进入锁屏和通知中心，但不会弹横幅。请在通知上选择“显式发送”，或到设置里关闭静默推送。")
                     : (!push.bannerAllowed
                        ? Tr("系统横幅已关闭：请在通知设置里把横幅样式改为“横幅”或“持续”，否则消息只会进入通知中心。")
                        : Tr("关闭预览后，通知只显示“你收到一条新消息”。"))))
            }

            Section {
                Toggle(Tr("免打扰"), isOn: $muteOn)
                if muteOn {
                    DatePicker(Tr("开始"),
                               selection: Binding(
                                get: { Self.time(n.muteStart, 22, 0) },
                                set: { n.muteStart = Self.hhmm($0) }),
                               displayedComponents: .hourAndMinute)
                    DatePicker(Tr("结束"),
                               selection: Binding(
                                get: { Self.time(n.muteEnd, 7, 0) },
                                set: { n.muteEnd = Self.hhmm($0) }),
                               displayedComponents: .hourAndMinute)
                }
            } header: {
                Text(Tr("专注"))
            } footer: {
                Text(Tr("免打扰时段里收到消息不响不震，进 App 仍会显示未读提醒。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("通知"))
        .navigationBarTitleDisplayMode(.large)
        .hidesTabBar()
        .task {
            n = await API.shared.notifySettings()
            muteOn = !(n.muteStart.isEmpty || n.muteEnd.isEmpty)
            if !muteOn { n.muteStart = ""; n.muteEnd = "" }
            PushCenter.shared.start()
        }
        .onChange(of: muteOn) { on in
            if on { n.muteStart = "22:00"; n.muteEnd = "07:00" }
            else { n.muteStart = ""; n.muteEnd = "" }
            Task {
                await API.shared.setNotify([
                    "muteStart": n.muteStart,
                    "muteEnd": n.muteEnd
                ])
                LocalNotify.settings = n
            }
        }
    }

    private func row(_ title: String, _ value: Binding<Bool>, _ key: String) -> some View {
        Toggle(title, isOn: Binding(
            get: { value.wrappedValue },
            set: { v in
                value.wrappedValue = v
                Task {
                    await API.shared.setNotify([key: v])
                    LocalNotify.settings = n
                }
            }
        ))
    }

    static func hhmm(_ d: Date) -> String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"; return f.string(from: d)
    }
    static func time(_ s: String, _ h: Int, _ m: Int) -> Date {
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        if let d = f.date(from: s) { return d }
        var c = DateComponents(); c.hour = h; c.minute = m
        return Calendar.current.date(from: c) ?? Date()
    }
}

struct GeneralView: View {
    @ObservedObject private var lang = LangStore.shared
    @ObservedObject private var fontStore = AppFontStore.shared
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var showTheme = false
    @State private var showLang = false
    @State private var showBg = false
    @State private var showBgPick = false
    @State private var showStorage = false
    @State private var showHistory = false
    @State private var showVoice = false
    @ObservedObject private var voiceStore = VoiceChangerStore.shared

    var body: some View {
        List {
            Section {
                link(Tr("外观"),
                     app.appearance == "dark" ? Tr("石墨黑")
                         : (app.appearance == "light" ? Tr("羊脂白") : Tr("跟随系统")),
                     key: "g.theme")
                link(Tr("字体与字号"),
                     fontSummary,
                     key: "g.font")
                link(Tr("界面语言"), Lang.name, key: "g.lang")
                link(Tr("聊天背景"),
                     (app.me?.chatBackground ?? "auto") == "auto" ? Tr("恢复默认") : Tr("自定义"),
                     key: "g.chatbg")
            }
            Section {
                link(Tr("存储空间"), "", key: "g.storage")
                link(Tr("聊天记录管理"), "", key: "g.history")
                link(Tr("语音变声"), voiceStore.current.name, key: "g.voice")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("通用"))
        .hidesTabBar()
    }

    private func link(_ title: String, _ value: String, key: String) -> some View {
        NavigationLink {
            switch key {
            case "g.theme": AppearanceView()
            case "g.font": FontSettingsView()
            case "g.lang": LanguageView()
            case "g.chatbg": ChatBackgroundSheet()
            case "g.storage": StorageView()
            case "g.history": ChatHistoryView()
            case "g.voice": VoiceChangerView()
            default: EmptyView()
            }
        } label: {
            LabeledContent {
                Text(value)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            } label: {
                Text(title)
                    .foregroundStyle(.primary)
            }
        }
    }

    private var fontSummary: String {
        let family = fontStore.family.isEmpty ? Tr("苹方 · 默认") : fontStore.family
        return family + " · \(Int(fontStore.scale * 100))%"
    }

    private func row(_ title: String, _ value: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            LabeledContent {
                Text(value)
                    .foregroundStyle(.secondary)
            } label: {
                Text(title)
                    .foregroundStyle(.primary)
            }
        }
    }

    private func setLang(_ code: String) {
        Lang.code = code
        app.show(code == "en" ? "Language switched to English" : "界面语言已切成中文")
        dismiss()

    }

    private func changeBg(_ image: UIImage) {
        Task {
            if let url = try? await API.shared.uploadOriginal(image: image) {
                await API.shared.changeBackground(url)
                app.me = try? await API.shared.me()
            }
        }
    }
}

struct AppearanceView: View {
    @ObservedObject private var lang = LangStore.shared
    @StateObject private var festival = FestivalCenter.shared
    @EnvironmentObject var app: AppState
    @Environment(\.colorScheme) private var systemColorScheme

    private var effectiveMode: String {
        if app.appearance == "auto" {
            return systemColorScheme == .dark ? "dark" : "light"
        }
        return app.appearance == "dark" ? "dark" : "light"
    }

    var body: some View {
        List {
            Section(header: Text(Tr("外观"))) {
                HStack(alignment: .top, spacing: 18) {
                    appearanceChoice(
                        mode: "light",
                        title: Tr("羊脂白"),
                        selected: effectiveMode == "light"
                    )
                    appearanceChoice(
                        mode: "dark",
                        title: Tr("石墨黑"),
                        selected: effectiveMode == "dark"
                    )
                }
                .padding(.vertical, 8)
                .listRowInsets(EdgeInsets(top: 10, leading: 20, bottom: 12, trailing: 20))
                .listRowBackground(Color.clear)
            }

            Section {
                Toggle(isOn: Binding(
                    get: { app.appearance == "auto" },
                    set: { automatic in
                        if automatic {
                            app.setAppearance("auto")
                        } else {
                            app.setAppearance(systemColorScheme == .dark ? "dark" : "light")
                        }
                    }
                )) {
                    Text(Tr("自动"))
                }

                FestivalWinterThemeToggle()
            }

            if app.me?.ops == true {
                Section {
                    festivalPreviewRow(
                        kind: nil,
                        title: Tr("自动（按日期）"),
                        detail: Tr("按真实日期切换，不提前触发祝福")
                    )
                    ForEach(FestivalKind.allCases, id: \.self) { kind in
                        festivalPreviewRow(
                            kind: kind,
                            title: kind.previewTitle,
                            detail: kind.previewDetail
                        )
                    }
                } header: {
                    Text(Tr("节日主题管理"))
                } footer: {
                    Text(Tr("仅管理员可见，用于提前检查节日皮肤；预览不会消耗真实节日祝福。"))
                }
            }

        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("外观与显示"))
        .navigationBarTitleDisplayMode(.large)
        .hidesTabBar()
        .animation(.easeInOut(duration: 0.38), value: effectiveMode)
        .animation(.easeInOut(duration: 0.38), value: app.appearance)
    }

    private func festivalPreviewRow(
        kind: FestivalKind?,
        title: String,
        detail: String
    ) -> some View {
        let selected = festival.previewKind == kind
        let tint = kind.map {
            FestivalTheme.theme(for: $0).accent(
                dark: systemColorScheme == .dark
            )
        } ?? Color(uiColor: .systemBlue)
        let symbol: String = {
            switch kind {
            case let .some(kind):
                return kind.previewSymbol
            default:
                return "calendar"
            }
        }()
        return Button {
            festival.activatePreview(
                kind,
                accountID: app.me?.id ?? ""
            )
            UISelectionFeedbackGenerator().selectionChanged()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 30, height: 30)
                    .background(
                        tint.opacity(0.12),
                        in: RoundedRectangle(
                            cornerRadius: 8,
                            style: .continuous
                        )
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(CheckmarkVisual.blue)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(selected ? Tr("已选择") : "")
    }

    private func appearanceChoice(mode: String, title: String, selected: Bool) -> some View {
        Button {
            app.setAppearance(mode)
        } label: {
            VStack(spacing: 9) {
                AppearanceHomePreview(dark: mode == "dark", selected: selected)
                HStack(spacing: 6) {
                    Text(title)
                        .font(pfStyled(size: 15))
                        .foregroundStyle(.primary)
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(CheckmarkVisual.blue)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityValue(selected ? Tr("已选择") : "")
    }
}

private struct AppearanceHomePreview: View {
    let dark: Bool
    let selected: Bool

    private var panel: Color {
        dark ? Color(white: 0.10) : Color(white: 0.97)
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 27, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0xA7A8AB),
                            Color(hex: 0x45474B),
                            Color(hex: 0x16171A),
                            Color(hex: 0x5C5E63),
                            Color(hex: 0x202126)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 27, style: .continuous)
                        .stroke(
                            AngularGradient(
                                colors: [
                                    Color.white.opacity(0.72),
                                    Color.white.opacity(0.10),
                                    Color.black.opacity(0.48),
                                    Color.white.opacity(0.26),
                                    Color.white.opacity(0.72)
                                ],
                                center: .center
                            ),
                            lineWidth: 1
                        )
                }

            RoundedRectangle(cornerRadius: 24.8, style: .continuous)
                .stroke(Color.black.opacity(0.92), lineWidth: 2.2)
                .padding(2)

            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: dark
                            ? [Color(red: 0.10, green: 0.15, blue: 0.31),
                               Color(red: 0.02, green: 0.03, blue: 0.07)]
                            : [Color(red: 0.53, green: 0.74, blue: 0.98),
                               Color(red: 0.92, green: 0.96, blue: 1.00)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    LinearGradient(
                        stops: [
                            .init(color: Color.white.opacity(0.24), location: 0),
                            .init(color: Color.white.opacity(0.045), location: 0.30),
                            .init(color: Color.clear, location: 0.52),
                            .init(color: Color.white.opacity(0.08), location: 0.82),
                            .init(color: Color.clear, location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
                }
                .padding(5)

            VStack(spacing: 8) {
                HStack {
                    Text("9:41")
                        .font(.system(size: 7.5, weight: .semibold, design: .rounded))
                    Spacer()
                    HStack(spacing: 2.5) {
                        Image(systemName: "cellularbars")
                        Image(systemName: "wifi")
                        Image(systemName: "battery.75")
                    }
                    .font(.system(size: 6.5, weight: .semibold))
                }
                .foregroundStyle(dark ? Color.white : Color.black)
                .padding(.horizontal, 13)
                .padding(.top, 8)

                HStack {
                    previewWidget(icon: "clock.fill", tint: C.green)
                    previewWidget(icon: "calendar", tint: .red)
                }
                .padding(.horizontal, 10)
                HStack {
                    previewWidget(icon: "message.fill", tint: .green)
                    previewWidget(icon: "camera.fill", tint: .gray)
                }
                .padding(.horizontal, 10)

                HStack(spacing: 5) {
                    Circle().fill(Color.white.opacity(0.82))
                    Circle().fill(Color.white.opacity(0.38))
                }
                .frame(width: 17, height: 5)

                Spacer(minLength: 0)

                HStack(spacing: 9) {
                    miniAppIcon("message.fill", tint: .green)
                    miniAppIcon("person.2.fill", tint: .blue)
                    miniAppIcon("safari.fill", tint: .cyan)
                    miniAppIcon("person.crop.circle.fill", tint: .gray)
                }
                .padding(.horizontal, 10)
                .frame(height: 38)
                .background(panel.opacity(0.62),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 9)

                Capsule()
                    .fill(dark ? Color.white.opacity(0.78) : Color.black.opacity(0.68))
                    .frame(width: 34, height: 3)
                    .padding(.bottom, 5)
            }

            Capsule()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.black,
                            Color(hex: 0x090A0C),
                            Color.black
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 32, height: 9)
                .offset(y: -96)
                .overlay(alignment: .trailing) {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(hex: 0x2B3550),
                                    Color(hex: 0x050608)
                                ],
                                center: .center,
                                startRadius: 0,
                                endRadius: 3
                            )
                        )
                        .frame(width: 4.5, height: 4.5)
                        .overlay {
                            Circle().stroke(Color.white.opacity(0.16), lineWidth: 0.35)
                        }
                        .offset(x: -5)
                }

            VStack {
                HStack {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(hex: 0xB7B9BD),
                                    Color(hex: 0x34363B)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 2.3, height: 17)
                        .offset(x: -1.2, y: -38)
                    Spacer()
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(hex: 0xC2C4C8),
                                    Color(hex: 0x3A3C41)
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: 2.3, height: 27)
                        .offset(x: 1.2, y: -32)
                }
                Spacer()
            }
        }
        .frame(width: 112, height: 216)
        .overlay(alignment: .topTrailing) {
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, CheckmarkVisual.blue)
                    .padding(4)
            }
        }
        .shadow(color: Color.black.opacity(dark ? 0.26 : 0.15), radius: 3, y: 2)
        .shadow(color: Color.black.opacity(dark ? 0.24 : 0.13), radius: 12, y: 7)
    }

    private func previewWidget(icon: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(tint, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Capsule().fill(Color.primary.opacity(0.25)).frame(width: 26, height: 3)
                Capsule().fill(Color.primary.opacity(0.13)).frame(width: 18, height: 3)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .frame(height: 31)
        .background(panel.opacity(0.90), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func miniAppIcon(_ symbol: String, tint: Color) -> some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(tint.opacity(0.86))
            .frame(width: 19, height: 19)
            .overlay {
                Image(systemName: symbol)
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(.white)
            }
    }
}

struct LanguageView: View {
    @ObservedObject private var lang = LangStore.shared
    @EnvironmentObject var app: AppState

    private let options: [(code: String, name: String, detail: String)] = [
        ("zh", "简体中文", "Chinese"),
        ("en", "English", "English"),
        ("ru", "Русский", "Russian"),
        ("ja", "日本語", "Japanese")
    ]

    private func languageDetail(_ option: (code: String, name: String, detail: String)) -> String {
        guard Lang.isJapanese else { return option.detail }
        switch option.code {
        case "zh": return "中国語"
        case "en": return "英語"
        case "ru": return "ロシア語"
        default: return "日本語"
        }
    }

    var body: some View {
        List {
            Section {
                ForEach(options, id: \.code) { option in
                    Button {
                        setLanguage(option.code)
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(option.name)
                                    .foregroundStyle(.primary)
                                Text(languageDetail(option))
                                    .font(pfStyled(size: 13))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if Lang.code == option.code {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(CheckmarkVisual.blue)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                }
            } footer: {
                Text(Tr("切换后立即生效，当前页面会直接更新。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("界面语言"))
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBar()
    }

    private func setLanguage(_ code: String) {
        guard Lang.code != code else { return }
        Lang.code = code
        switch code {
        case "en":
            app.show("Language switched to English")
        case "ru":
            app.show("Язык интерфейса переключён на русский")
        case "ja":
            app.show("表示言語を日本語に切り替えました")
        default:
            app.show("界面语言已切换为中文")
        }
    }
}

struct PrivacySettings: Equatable {
    var needVerify = true
    var strangerMoments = false
    var addByWx = true
    var addByPhone = true
    var addByGroup = true
    var addByQR = true

    var momentsRange = "all"
}

struct NotifySettings: Equatable {
    var on = true
    var sound = true
    var vibrate = true
    var showDetail = true
    var muteStart = ""
    var muteEnd = ""
}

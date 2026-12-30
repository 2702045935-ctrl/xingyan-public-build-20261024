import SwiftUI

struct ProfileEditView: View {
    private enum InputField: Hashable {
        case nickname
        case patText
        case bio
    }

    private enum AvatarMutationState: Equatable {
        case idle(String)
        case uploading(previous: String, local: String, revision: Int)
        case confirming(previous: String, local: String, url: String, revision: Int)
        case committed(previous: String, url: String, revision: Int)
        case localPending(previous: String, local: String, revision: Int)
        case failed(previous: String, message: String, revision: Int)
    }

    private struct ProfileForm: Equatable {
        var nickname = ""
        var bio = ""
        var region = ""
        var gender = "male"
        var phone = ""
        var birthday = ""
        var patText = ""

        init() {}

        init(_ user: User?) {
            nickname = user?.nickname ?? ""
            bio = user?.bio ?? ""
            region = user?.region ?? ""
            gender = user?.gender == "female" ? "female" : "male"
            phone = user?.phone ?? ""
            birthday = user?.birthday ?? ""
            patText = user?.patText ?? ""
        }
    }

    private struct ProfileEditState: Equatable {
        enum Phase: Equatable {
            case loading
            case ready
            case saving(Set<String>)
            case failed(String)
        }

        var form = ProfileForm()
        var baseline: ProfileForm?
        var phase: Phase = .loading
        var avatar: AvatarMutationState = .idle("")
        var avatarRevision = 0
        var saveGeneration = 0

        mutating func hydrate(_ user: User?, force: Bool) {
            let remote = ProfileForm(user)
            if !force, let baseline, form != baseline {
                return
            }
            form = remote
            baseline = remote
            phase = .ready
        }

        mutating func beginSave(_ fields: Set<String>) -> Int {
            saveGeneration += 1
            phase = .saving(fields)
            return saveGeneration
        }

        mutating func finishSave(
            generation: Int,
            user: User?,
            fields: [String: Any]
        ) {
            guard generation == saveGeneration else { return }
            if let user {
                form = ProfileForm(user)
            } else {
                for key in fields.keys {
                    guard let value = fields[key] as? String else { continue }
                    switch key {
                    case "nickname": form.nickname = value
                    case "bio": form.bio = value
                    case "region": form.region = value
                    case "gender": form.gender = value
                    case "phone": form.phone = value
                    case "birthday": form.birthday = value
                    case "patText": form.patText = value
                    default: break
                    }
                }
            }
            baseline = form
            phase = .ready
        }

        mutating func failSave(generation: Int, message: String) {
            guard generation == saveGeneration else { return }
            phase = .failed(message)
        }
    }

    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var growth = GrowthStore.shared

    @ObservedObject private var ring = Ringtone.shared
    @State private var showRingtone = false
    @State private var showBirthday = false
    @State private var showRegion = false

    @State private var showGender = false
    @State private var showPhone = false
    @State private var showPhoto = false
    @State private var profile = ProfileEditState()
    @State private var showMyQR = false

    @State private var showUsername = false

    @FocusState private var focusedInput: InputField?

    private let gold = Color(hex: 0xF0C24B)

    private enum Layout {
        static let pageInset: CGFloat = 16
        static let contentInset: CGFloat = 16
        static let cardRadius: CGFloat = 18
        static let rowMinHeight: CGFloat = 56
        static let iconTileSize: CGFloat = 30
        static let dividerInset: CGFloat = 58
    }

    private var nickname: String {
        get { profile.form.nickname }
        nonmutating set { profile.form.nickname = newValue }
    }

    private var bio: String {
        get { profile.form.bio }
        nonmutating set { profile.form.bio = newValue }
    }

    private var region: String {
        get { profile.form.region }
        nonmutating set { profile.form.region = newValue }
    }

    private var gender: String {
        get { profile.form.gender }
        nonmutating set { profile.form.gender = newValue }
    }

    private var phone: String {
        get { profile.form.phone }
        nonmutating set { profile.form.phone = newValue }
    }

    private var birthday: String {
        get { profile.form.birthday }
        nonmutating set { profile.form.birthday = newValue }
    }

    private var patText: String {
        get { profile.form.patText }
        nonmutating set { profile.form.patText = newValue }
    }

    private var identityName: String {
        let typed = nickname.trimmingCharacters(in: .whitespacesAndNewlines)
        if !typed.isEmpty { return typed }
        let current = (app.me?.name ?? "").trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return current.isEmpty ? Tr("个人资料") : current
    }

    private var identityHandle: String {
        let username = (app.me?.username ?? "").trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        return username.isEmpty ? Tr("未设置星言号") : "@" + username
    }

    private var busy: Bool {
        if case .saving = profile.phase { return true }
        return false
    }

    private var avatarState: AvatarMutationState {
        get { profile.avatar }
        nonmutating set { profile.avatar = newValue }
    }

    private var avatarRevision: Int {
        get { profile.avatarRevision }
        nonmutating set { profile.avatarRevision = newValue }
    }

    private var avatarDisplayPath: String {
        switch avatarState {
        case .idle(let path):
            return path
        case .uploading(_, let local, _):
            return local
        case .confirming(_, _, let url, _), .committed(_, let url, _):
            return url
        case .localPending(_, let local, _):
            return local
        case .failed(let previous, _, _):
            return previous
        }
    }

    private var avatarBusy: Bool {
        switch avatarState {
        case .uploading, .confirming:
            return true
        case .idle, .committed, .localPending, .failed:
            return false
        }
    }

    private var committedAvatar: String {
        guard case .committed(_, let url, _) = avatarState else { return "" }
        return url
    }

    var body: some View {
        List {
            Section {
                profileIdentityHeader
                    .listRowSeparator(.hidden)
            }

            nativeBasicSection
            nativeAccountSection
            nativeDetailsSection
        }
        .listStyle(.insetGrouped)
        .environment(\.defaultMinListRowHeight, 44)
        .scrollDismissesKeyboard(.interactively)
        .background(profileEditCanvas)
        .navigationTitle(Tr("编辑主页"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if busy || avatarBusy {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Button(Tr("保存")) {
                        focusedInput = nil
                        save()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .toolbarBackground(profileEditCanvas, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .hidesTabBar()
        .interactiveDismissDisabled(busy || avatarBusy)
        .onAppear {
            hydrateAvatarOnAppear()
            fillFromMe(force: true)
        }

        .onChange(of: app.me) { _ in fillFromMe(force: false) }
        .onChange(of: app.me?.avatar) { value in
            acceptRemoteAvatar(value)
        }
        .sheet(isPresented: $showPhoto) {
            NativeAvatarPicker { image in
                changeAvatar(image)
            }
        }

        .navigationDestination(isPresented: $showRegion) {
            RegionPickerSheet { r in region = r }
        }
        .navigationDestination(isPresented: $showBirthday) {
            BirthdayPickerSheet(birthday: $profile.form.birthday)
        }
        .navigationDestination(isPresented: $showPhone) {
            PhoneChangeSheet().environmentObject(app)
        }
        .navigationDestination(isPresented: $showRingtone) {
            RingtonePicker()
        }
        .navigationDestination(isPresented: $showMyQR) {
            MyQRView()
        }
        .navigationDestination(isPresented: $showUsername) {
            UsernameChangeSheet().environmentObject(app)
        }

        .confirmationDialog(Tr("性别"), isPresented: $showGender, titleVisibility: .visible) {
            Button(Tr("男")) { gender = "male"; saveNow(["gender": "male"]) }
            Button(Tr("女")) { gender = "female"; saveNow(["gender": "female"]) }
            Button(Tr("取消"), role: .cancel) { }
        }

        .onChange(of: region) { v in
            if v != (app.me?.region ?? "") { saveNow(["region": v]) }
        }
        .onChange(of: birthday) { v in
            if v != (app.me?.birthday ?? "") { saveNow(["birthday": v]) }
        }
    }

    private var profileEditCanvas: Color {
        C.pageBg
    }

    private var editTopBar: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(C.label)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)

            Text(Tr("编辑主页"))
                .font(.system(size: 17, weight: .semibold))
                .frame(maxWidth: .infinity)

            Button {
                focusedInput = nil
                save()
            } label: {
                Group {
                    if busy || avatarBusy {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Text(Tr("保存"))
                            .font(.system(size: 14, weight: .semibold))
                    }
                }
                .foregroundStyle(
                    busy || avatarBusy ? C.subLabel : C.label
                )
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(C.fieldBg, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(busy || avatarBusy)
        }
        .padding(.horizontal, 12)
        .frame(height: 52)
        .background(profileEditCanvas)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(C.hairline.opacity(0.62))
                .frame(height: 0.5)
        }
    }

    private var editHero: some View {
        ZStack(alignment: .topLeading) {
            ZStack(alignment: .bottomLeading) {
                DepthHeroCover(
                    path: app.me?.momentCover ?? "",
                    height: 230
                )
                LinearGradient(
                    colors: [.clear, .black.opacity(0.46)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .frame(height: 230)
            .clipShape(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
            )

            Button { showPhoto = true } label: {
                ZStack(alignment: .bottomTrailing) {
                    Avatar(
                        path: avatarDisplayPath,
                        size: 82,
                        radius: 41,
                        circle: true,
                        level: growth.shownLevel
                    )
                    .overlay {
                        Circle().stroke(
                            Color.primary.opacity(0.16),
                            lineWidth: 1
                        )
                    }

                    Image(systemName: "camera.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Color(hex: 0x9A6BFF), in: Circle())
                        .overlay {
                            Circle().stroke(
                                profileEditCanvas,
                                lineWidth: 2
                            )
                        }
                        .offset(x: 1, y: 1)
                }
                .frame(width: 82, height: 82, alignment: .bottomTrailing)
            }
            .buttonStyle(.plain)
            .padding(.leading, 16)
            .padding(.top, 190)
            .accessibilityLabel(Tr("更换头像"))
        }
        .frame(height: 258, alignment: .top)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, -16)
    }

    private var editPrimaryCard: some View {
        VStack(spacing: 0) {
            editFieldRow(
                Tr("昵称"),
                text: $profile.form.nickname,
                placeholder: Tr("请输入昵称"),
                field: .nickname
            )
            editDivider
            editValueRow(
                Tr("星言号"),
                (app.me?.username?.isEmpty == false)
                    ? (app.me?.username ?? "—") : "—"
            ) {
                showUsername = true
            }
            editDivider
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 12) {
                    Text(Tr("个人介绍"))
                        .font(.system(size: 15))
                        .foregroundStyle(C.label)
                        .frame(width: 72, alignment: .leading)
                        .padding(.top, 2)

                    TextField(
                        Tr("介绍一下自己"),
                        text: $profile.form.bio,
                        axis: .vertical
                    )
                    .lineLimit(2...4)
                    .font(.system(size: 15))
                    .focused($focusedInput, equals: .bio)
                    .submitLabel(.done)
                }
                Text("\(bio.count)/80")
                    .font(.system(size: 10.5))
                    .foregroundStyle(C.subLabel)
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            editDivider
            editFieldRow(
                Tr("星语提示"),
                text: $profile.form.patText,
                placeholder: Tr("收到一束星光"),
                field: .patText
            )
        }
        .background(editCardBackground)
    }

    private var editDetailsCard: some View {
        VStack(spacing: 0) {
            editValueRow(Tr("性别"),
                         gender == "female" ? Tr("女") : Tr("男")) {
                showGender = true
            }
            editDivider
            editValueRow(Tr("地区"),
                         region.isEmpty ? Tr("未设置") : region) {
                showRegion = true
            }
            editDivider
            editValueRow(Tr("生日"),
                         birthday.isEmpty ? Tr("未设置") : birthday) {
                showBirthday = true
            }
        }
        .background(editCardBackground)
    }

    private var editContactCard: some View {
        VStack(spacing: 0) {
            editValueRow(
                Tr("手机号"),
                phone.isEmpty ? Tr("未绑定") : maskPhone(phone)
            ) {
                showPhone = true
            }
            editDivider
            editValueRow(Tr("来电铃声"), ring.currentName) {
                showRingtone = true
            }
        }
        .background(editCardBackground)
    }

    private var editCardBackground: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(C.cardBg)
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(C.hairline.opacity(0.58), lineWidth: 0.55)
            }
    }

    private var editDivider: some View {
        HairLine(inset: 14)
    }

    private func editFieldRow(
        _ title: String,
        text: Binding<String>,
        placeholder: String,
        field: InputField
    ) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(C.label)
                .frame(width: 72, alignment: .leading)
            TextField(placeholder, text: text)
                .font(.system(size: 15))
                .multilineTextAlignment(.trailing)
                .textInputAutocapitalization(.never)
                .focused($focusedInput, equals: field)
                .submitLabel(.done)
                .onSubmit { focusedInput = nil }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 54)
    }

    private func editValueRow(
        _ title: String,
        _ value: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(title)
                    .font(.system(size: 15))
                    .foregroundStyle(C.label)
                Spacer(minLength: 8)
                Text(value)
                    .font(.system(size: 14))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.55))
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var profileIdentityHeader: some View {
        VStack(spacing: 12) {
            Button {
                showPhoto = true
            } label: {
                ZStack(alignment: .bottomTrailing) {
                    Avatar(
                        path: avatarDisplayPath,
                        size: 108,
                        radius: 54,
                        circle: true,
                        level: growth.shownLevel
                    )
                    .overlay {
                        Circle()
                            .stroke(
                                Color.primary.opacity(0.10),
                                lineWidth: 0.8
                            )
                    }
                    .shadow(
                        color: Color.black.opacity(0.08),
                        radius: 10,
                        y: 4
                    )

                    ZStack {
                        Circle()
                            .fill(C.green)
                        if avatarBusy {
                            ProgressView()
                                .controlSize(.mini)
                                .tint(.white)
                        } else {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(width: 32, height: 32)
                    .overlay {
                        Circle()
                            .stroke(profileEditCanvas, lineWidth: 3)
                    }
                    .offset(x: 2, y: 2)
                }
                .contentShape(Circle())
            }
            .buttonStyle(MenuPressStyle())
            .accessibilityLabel(Tr("更换头像"))
            .accessibilityHint(Tr("选择新的头像"))

            VStack(spacing: 4) {
                HStack(spacing: 6) {
                    Text(identityName)
                        .nicknameStyle(.profile)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                    if growth.shownLevel > 0 {
                        QQLevelBadge(
                            level: growth.shownLevel,
                            size: 15,
                            maxIcons: 3
                        )
                        .fixedSize()
                    }
                }
                Text(identityHandle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            HStack(spacing: 10) {
                profileHeaderAction(
                    title: Tr("更换头像"),
                    symbol: "camera.fill"
                ) {
                    showPhoto = true
                }
                profileHeaderAction(
                    title: Tr("我的二维码"),
                    symbol: "qrcode"
                ) {
                    showMyQR = true
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .listRowInsets(
            EdgeInsets(top: 4, leading: 16, bottom: 6, trailing: 16)
        )
        .listRowBackground(Color.clear)
    }

    private func profileHeaderAction(
        title: String,
        symbol: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.footnote.weight(.medium))
            }
            .foregroundStyle(C.label)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(C.fieldBg, in: Capsule())
            .overlay {
                Capsule().stroke(C.hairline.opacity(0.62), lineWidth: 0.5)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(MenuPressStyle())
    }

    private func profileIcon(
        _ symbol: String,
        tint: Color = AppSemanticColor.accent
    ) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(tint)
            .frame(
                width: Layout.iconTileSize,
                height: Layout.iconTileSize
            )
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(tint.opacity(0.11))
            )
    }

    private func profileCard<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(spacing: 0) {
            content()
        }
        .background(editCardBackground)
        .clipShape(
            RoundedRectangle(
                cornerRadius: Layout.cardRadius,
                style: .continuous
            )
        )
        .listRowInsets(
            EdgeInsets(
                top: 0,
                leading: Layout.pageInset,
                bottom: 0,
                trailing: Layout.pageInset
            )
        )
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    private var profileCardDivider: some View {
        HairLine(inset: Layout.dividerInset)
    }

    private func profileFieldRow(
        _ title: String,
        symbol: String,
        text: Binding<String>,
        placeholder: String,
        field: InputField,
        limit: Int,
        countText: String
    ) -> some View {
        let bounded = Binding<String>(
            get: { text.wrappedValue },
            set: { value in
                text.wrappedValue = String(value.prefix(limit))
            }
        )
        return HStack(spacing: 12) {
            profileIcon(symbol)
            Text(title)
                .font(.body)
                .foregroundStyle(.primary)
                .lineLimit(1)
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 1) {
                TextField(placeholder, text: bounded)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .focused($focusedInput, equals: field)
                    .onSubmit { focusedInput = nil }
                Text(countText)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, Layout.contentInset)
        .frame(minHeight: Layout.rowMinHeight)
    }

    private func profileValueRow(
        _ title: String,
        _ value: String,
        symbol: String
    ) -> some View {
        HStack(spacing: 12) {
            profileIcon(symbol)
            Text(title)
                .font(.body)
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, Layout.contentInset)
        .frame(minHeight: Layout.rowMinHeight)
        .contentShape(Rectangle())
    }

    private var profileBioRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                profileIcon("text.alignleft")
                Text(Tr("个性签名"))
                    .font(.body)
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                Text("\(bio.count)/80")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
            TextField(
                Tr("写点介绍，让大家更了解你"),
                text: $profile.form.bio,
                axis: .vertical
            )
            .font(.body)
            .lineLimit(2...5)
            .focused($focusedInput, equals: .bio)
            .submitLabel(.done)
            .onSubmit { focusedInput = nil }
            .onChange(of: bio) { value in
                if value.count > 80 {
                    bio = String(value.prefix(80))
                }
            }
            .padding(.leading, Layout.iconTileSize + 12)
        }
        .padding(.horizontal, Layout.contentInset)
        .padding(.vertical, 12)
    }

    private var nativeBasicSection: some View {
        Section {
            profileCard {
                profileFieldRow(
                    Tr("昵称"),
                    symbol: "person.fill",
                    text: $profile.form.nickname,
                    placeholder: Tr("请输入昵称"),
                    field: .nickname,
                    limit: 16,
                    countText: "\(nickname.count)/16"
                )
                profileCardDivider
                profileBioRow
                profileCardDivider
                profileFieldRow(
                    Tr("星语提示"),
                    symbol: "sparkles",
                    text: $profile.form.patText,
                    placeholder: Tr("收到一束星光"),
                    field: .patText,
                    limit: 10,
                    countText: "\(patText.count)/10"
                )
            }
        } header: {
            Text(Tr("个人资料"))
        } footer: {
            Text(Tr("昵称最多 16 个字符，个性签名最多 80 个字符。"))
        }
    }

    private var nativeAccountSection: some View {
        Section {
            profileCard {
                Button {
                    showUsername = true
                } label: {
                    profileValueRow(
                        Tr("星言号"),
                        (app.me?.username?.isEmpty == false)
                            ? (app.me?.username ?? "—") : Tr("未设置"),
                        symbol: "at"
                    )
                }
                .buttonStyle(MenuPressStyle())

                profileCardDivider

                Button {
                    showPhone = true
                } label: {
                    profileValueRow(
                        Tr("手机号"),
                        phone.isEmpty ? Tr("未绑定") : maskPhone(phone),
                        symbol: "iphone"
                    )
                }
                .buttonStyle(MenuPressStyle())

                profileCardDivider

                Button {
                    showRingtone = true
                } label: {
                    profileValueRow(
                        Tr("来电铃声"),
                        ring.currentName,
                        symbol: "bell.fill"
                    )
                }
                .buttonStyle(MenuPressStyle())
            }
        } header: {
            Text(Tr("账号与联系"))
        } footer: {
            Text(Tr("星言号用于添加好友；手机号一年只能修改一次。"))
        }
    }

    private var nativeDetailsSection: some View {
        Section {
            profileCard {
                Button {
                    showGender = true
                } label: {
                    profileValueRow(
                        Tr("性别"),
                        gender == "female" ? Tr("女") : Tr("男"),
                        symbol: "person.2.fill"
                    )
                }
                .buttonStyle(MenuPressStyle())

                profileCardDivider

                Button {
                    showRegion = true
                } label: {
                    profileValueRow(
                        Tr("地区"),
                        region.isEmpty ? Tr("未设置") : region,
                        symbol: "mappin.and.ellipse"
                    )
                }
                .buttonStyle(MenuPressStyle())

                profileCardDivider

                Button {
                    showBirthday = true
                } label: {
                    profileValueRow(
                        Tr("生日"),
                        birthday.isEmpty ? Tr("未设置") : birthday,
                        symbol: "calendar"
                    )
                }
                .buttonStyle(MenuPressStyle())
            }
        } header: {
            Text(Tr("更多资料"))
        } footer: {
            Text(Tr("这些信息会显示在你的个人主页。"))
        }
    }

    private func fillFromMe(force: Bool) {
        guard let me = app.me else { return }
        profile.hydrate(me, force: force)
    }

    /// Presenting and dismissing the avatar picker can trigger onAppear again.
    /// Never let that lifecycle callback cancel an in-flight upload or replace
    /// a just-committed avatar with a stale profile snapshot.
    private func hydrateAvatarOnAppear() {
        switch avatarState {
        case .idle:
            avatarState = .idle(app.me?.avatarPath ?? "")
        case .uploading, .confirming, .committed:
            return
        case .localPending, .failed:
            return
        }
    }

    private func saveNow(_ fields: [String: Any]) {
        let generation = profile.beginSave(Set(fields.keys))
        Task {
            do {
                let updated = try await API.shared.updateMeChecked(fields)
                app.applyMyProfileFields(fields)
                if let updated {
                    app.applyMyProfileUser(updated)
                }
                profile.finishSave(
                    generation: generation,
                    user: updated,
                    fields: fields
                )
            } catch {
                profile.failSave(
                    generation: generation,
                    message: error.localizedDescription
                )
                app.show(error.localizedDescription)
            }
        }
    }

    private var headerCard: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                Button { showPhoto = true } label: {
                    Avatar(path: avatarDisplayPath, size: 84, radius: 42, circle: true, level: growth.shownLevel)
                        .overlay(Circle().stroke(gold.opacity(0.9), lineWidth: 1.6))
                        .shadow(color: Color.black.opacity(0.35), radius: 10, y: 4)
                }
                .buttonStyle(.plain)
                Button { showPhoto = true } label: {
                    Image(systemName: "camera.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 27, height: 27)
                        .background(Circle().fill(LinearGradient(colors: [C.green, C.green.opacity(0.78)],
                                                                 startPoint: .topLeading, endPoint: .bottomTrailing)))
                        .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 1.2))
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 6) {
                Text(app.me?.name ?? "")
                    .nicknameStyle(.profile)
                    .foregroundColor(.white)
                    .lineLimit(1)
                if growth.shownLevel > 0 {
                    QQLevelBadge(level: growth.shownLevel, size: 14, maxIcons: 3).fixedSize()
                }
            }
            HStack(spacing: 10) {
                Text(Tr("星言号") + "：" + (app.me?.username ?? "-"))
                    .font(systemTextFont(
                        13,
                        .regular,
                        relativeTo: .footnote
                    ))
                    .foregroundColor(.white.opacity(0.62))
                    .lineLimit(1)

                Button { showMyQR = true } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "qrcode").font(.system(size: 11, weight: .semibold))
                        Text(Tr("二维码")).font(pf(12))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.white.opacity(0.16)))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .padding(.horizontal, 16)
        .background(
            ZStack {
                LinearGradient(colors: [Color(hex: 0x1C2130), Color(hex: 0x2B2233), Color(hex: 0x14111A)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [gold.opacity(0.22), Color.clear],
                               center: .topTrailing, startRadius: 2, endRadius: 220)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var infoCard: some View {
        VStack(spacing: 0) {
            field(Tr("昵称"), $profile.form.nickname)
            HStack(spacing: 8) {
                Text(Tr("最多 16 个字符；不能用 < > \" ' / \\ 等符号，不能冒用官方或客服"))
                    .font(systemTextFont(
                        13,
                        .regular,
                        relativeTo: .footnote
                    ))
                    .foregroundColor(C.subLabel)
                Spacer(minLength: 0)
                Text("\(nickname.count)/16")
                    .font(systemTextFont(
                        13,
                        .medium,
                        relativeTo: .footnote
                    ))
                    .foregroundColor(nickname.count > 16 ? C.red : C.subLabel)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
            divider

            tapRow(Tr("性别"), gender == "female" ? Tr("女") : Tr("男")) { showGender = true }
            divider
            tapRow(Tr("地区"), region.isEmpty ? Tr("未设置") : region) { showRegion = true }
            divider
            tapRow(Tr("生日"), birthday.isEmpty ? Tr("未设置") : birthday) { showBirthday = true }
            divider
            field(Tr("个性签名"), $profile.form.bio)
            divider

            HStack(spacing: 8) {
                Text(Tr("星语提示"))
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundColor(C.label)
                    .frame(width: 82, alignment: .leading)

                Spacer(minLength: 8)
                TextField(Tr("收到一束星光"), text: $profile.form.patText)
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundColor(C.label)
                    .multilineTextAlignment(.trailing)
                    .onChange(of: patText) { v in
                        if v.count > 10 { patText = String(v.prefix(10)) }
                    }
            }
            .padding(.horizontal, 14)
            .frame(height: 56)
            HStack(spacing: 8) {
                Text(Tr("显示在好友发来的星语提醒后，最多 10 个字"))
                    .font(systemTextFont(13, .regular, relativeTo: .footnote))
                    .foregroundColor(C.subLabel)
                Spacer(minLength: 0)
                Text("\(patText.count)/10")
                    .font(systemTextFont(13, .medium, relativeTo: .footnote))
                    .foregroundColor(patText.count >= 10 ? C.red : C.subLabel)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 10)
        }
        .background { CardGlassBox(radius: 18) }
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(C.hairline, lineWidth: 0.6))
    }

    private var contactCard: some View {
        VStack(spacing: 0) {
            Button { showPhone = true } label: {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(LinearGradient(colors: [C.green, C.green.opacity(0.78)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 30, height: 30)
                        Image(systemName: "iphone")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    Text(Tr("手机号"))
                        .font(systemTextFont(17, .regular, relativeTo: .body))
                        .foregroundColor(C.label)
                    Spacer(minLength: 8)
                    Text(phone.isEmpty ? Tr("未绑定") : maskPhone(phone))
                        .font(systemTextFont(15, .regular, relativeTo: .subheadline))
                        .foregroundColor(C.subLabel)
                    Chevron(size: 8, line: 1.5)
                }
                .padding(.horizontal, 14)
                .frame(height: 56)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .background { CardGlassBox(radius: 18) }
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(C.hairline, lineWidth: 0.6))
    }

    private var ringCard: some View {
        Button { showRingtone = true } label: {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(LinearGradient(colors: [Color(hex: 0xB98CFF), Color(hex: 0x7A45D6)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 30, height: 30)
                    Image(systemName: "music.note")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("来电铃声"))
                        .font(systemTextFont(17, .regular, relativeTo: .body))
                        .foregroundColor(C.label)
                    Text(ring.currentName)
                        .font(systemTextFont(15, .regular, relativeTo: .subheadline))
                        .foregroundColor(C.subLabel)
                }
                Spacer(minLength: 0)
                Chevron(size: 8, line: 1.5)
            }
            .padding(.horizontal, 14)
            .frame(height: 60)
            .background { CardGlassBox(radius: 18) }
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(C.hairline, lineWidth: 0.6))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var avatarRow: some View {
        Button { showPhoto = true } label: {
            HStack(spacing: 12) {
                Text(Tr("头像"))
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundColor(C.label)
                Spacer(minLength: 8)
                Avatar(path: avatarDisplayPath, size: 48, radius: 6,
                       circle: false, level: growth.shownLevel)
                Chevron(size: 8, line: 1.5)
            }
            .padding(.horizontal, 14)
            .frame(height: 72)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var patRow: some View {
        HStack(spacing: 8) {
            Text(Tr("星语提示"))
                .font(systemTextFont(17, .regular, relativeTo: .body))
                .foregroundColor(C.label)
                .frame(width: 82, alignment: .leading)
            TextField(Tr("收到一束星光"), text: $profile.form.patText)
                .font(systemTextFont(17, .regular, relativeTo: .body))
                .foregroundColor(C.label)
                .multilineTextAlignment(.trailing)
                .onChange(of: patText) { v in
                    if v.count > 10 { patText = String(v.prefix(10)) }
                }
        }
        .padding(.horizontal, 14)
        .frame(height: 56)
    }

    private var phoneRow: some View {
        Button { showPhone = true } label: {
            HStack(spacing: 12) {
                Text(Tr("手机号"))
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundColor(C.label)
                Spacer(minLength: 8)
                Text(phone.isEmpty ? Tr("未绑定") : maskPhone(phone))
                    .font(systemTextFont(15, .regular, relativeTo: .subheadline))
                    .foregroundColor(C.subLabel)
                Chevron(size: 8, line: 1.5)
            }
            .padding(.horizontal, 14)
            .frame(height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var ringRow: some View {
        Button { showRingtone = true } label: {
            HStack(spacing: 12) {
                Text(Tr("来电铃声"))
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundColor(C.label)
                Spacer(minLength: 8)
                Text(ring.currentName)
                    .font(systemTextFont(15, .regular, relativeTo: .subheadline))
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)
                Chevron(size: 8, line: 1.5)
            }
            .padding(.horizontal, 14)
            .frame(height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var divider: some View { HairLine(inset: 14) }

    private func field(_ title: String, _ text: Binding<String>) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(systemTextFont(17, .regular, relativeTo: .body))
                .foregroundColor(C.label)
                .frame(width: 70, alignment: .leading)
            TextField("", text: text)
                .font(systemTextFont(17, .regular, relativeTo: .body))
                .foregroundColor(C.label)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 14)
        .frame(height: 56)
    }

    private func tapRow(_ title: String, _ value: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(spacing: 12) {
                Text(title)
                    .font(systemTextFont(17, .regular, relativeTo: .body))
                    .foregroundColor(C.label)
                Spacer(minLength: 8)
                Text(value)
                    .font(systemTextFont(15, .regular, relativeTo: .subheadline))
                    .foregroundColor(C.subLabel)
                    .lineLimit(1)
                Chevron(size: 8, line: 1.5)
            }
            .padding(.horizontal, 14)
            .frame(height: 56)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func linkLabel(_ title: String, _ value: String) -> some View {
        HStack(spacing: 12) {
            Text(title)
                .font(systemTextFont(17, .regular, relativeTo: .body))
                .foregroundColor(C.label)
            Spacer(minLength: 8)
            Text(value)
                .font(systemTextFont(15, .regular, relativeTo: .subheadline))
                .foregroundColor(C.subLabel)
                .lineLimit(1)
            Chevron(size: 8, line: 1.5)
        }
        .padding(.horizontal, 14)
        .frame(height: 56)
        .contentShape(Rectangle())
    }

    private func changeAvatar(_ image: UIImage) {
        guard !avatarBusy else { return }
        avatarRevision += 1
        let revision = avatarRevision
        let previous = avatarDisplayPath.isEmpty
            ? (app.me?.avatar ?? "")
            : avatarDisplayPath
        let localPath = stageLocalAvatarPreview(image)
        avatarState = .localPending(
            previous: previous,
            local: localPath,
            revision: revision
        )
        app.markMyAvatarPending(path: localPath)
        app.schedulePendingMyAvatarSync()
    }

    private func save() {
        guard !avatarBusy else { return }
        let guardedAvatar = committedAvatar
        var fields: [String: Any] = [
            "nickname": nickname,
            "bio": bio,
            "region": region,
            "gender": gender,
            "birthday": birthday,
            "patText": patText
        ]
        if !phone.isEmpty && phone != (app.me?.phone ?? "") {
            fields["phone"] = phone
        }
        let generation = profile.beginSave(Set(fields.keys))
        Task {
            do {
                let updated = try await API.shared.updateMeChecked(fields)
                if var updated {
                    if !guardedAvatar.isEmpty,
                       !guardedAvatar.hasPrefix("local-"),
                       updated.avatar != guardedAvatar {
                        updated.avatar = guardedAvatar
                    }
                    app.applyMyProfileUser(updated)
                } else {
                    app.applyMyProfileFields(fields)
                }
                let finalAvatar = guardedAvatar.isEmpty
                    ? (app.me?.avatarPath ?? "")
                    : guardedAvatar
                avatarState = .idle(finalAvatar)
                profile.finishSave(
                    generation: generation,
                    user: updated,
                    fields: fields
                )
            } catch {
                profile.failSave(
                    generation: generation,
                    message: error.localizedDescription
                )
                app.show(error.localizedDescription)
                return
            }
            await app.loadContacts()
            app.show(Tr("已保存"))
            dismiss()
        }
    }

    private func acceptRemoteAvatar(_ value: String?) {
        switch avatarState {
        case .idle:
            avatarState = .idle(value ?? "")
        case .localPending(_, let local, _):
            guard let value, !value.isEmpty, value != local else { return }
            avatarState = .idle(value)
        case .failed(_, _, _):
            avatarState = .idle(value ?? avatarDisplayPath)
        case .uploading, .confirming:
            return
        case .committed(_, let url, _):
            guard value == url else { return }
            avatarState = .idle(url)
        }
    }
}

struct UsernameChangeSheet: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var busy = false
    @State private var err = ""

    private var nextChangeText: String {
        guard let s = app.me?.usernameUpdatedAt, !s.isEmpty else { return "" }
        var t = ISO8601DateFormatter().date(from: s)
        if t == nil {
            let f = DateFormatter()
            f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
            t = f.date(from: s)
        }
        guard let t else { return "" }
        let can = t.addingTimeInterval(365 * 24 * 60 * 60)
        if can <= Date() { return "" }
        return Tr("下次可改：") + TimeFmt.yearMonthDay(can)
    }

    var body: some View {
        VStack(spacing: 0) {
            NavBar(title: Tr("星言号"), back: { dismiss() }) {
                Button { save() } label: {
                    Text(busy ? Tr("保存中…") : Tr("保存"))
                        .font(pf(15, .medium))
                        .foregroundColor(name.isEmpty || busy ? C.subLabel : C.green)
                        .frame(height: L.navH)
                        .padding(.trailing, 16)
                }
                .buttonStyle(.plain)
                .disabled(name.isEmpty || busy)
            }

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        Text(Tr("星言号")).font(pf(16)).foregroundColor(C.label)
                        TextField("", text: $name)
                            .font(pf(16))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .multilineTextAlignment(.trailing)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: 54)
                    HairLine(inset: 16)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(Tr("3-24 位字母、数字或下划线；一年只能改一次。"))
                            .font(pf(12.5)).foregroundColor(C.subLabel)
                        if !nextChangeText.isEmpty {
                            Text(nextChangeText).font(pf(12.5)).foregroundColor(C.subLabel)
                        }
                        if !err.isEmpty {
                            Text(err).font(pf(12.5)).foregroundColor(C.red)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                }
                .background(C.cardBg)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 14)
                .padding(.top, 12)
            }
            .background(C.pageBg)
        }
        .background(C.pageBg.ignoresSafeArea(edges: .top))
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack { dismiss() }
        .hidesTabBar()
        .onAppear { name = app.me?.username ?? "" }
    }

    private func save() {
        let want = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard want != (app.me?.username ?? "") else { dismiss(); return }
        busy = true
        err = ""
        Task {
            do {
                let fields: [String: Any] = ["username": want]
                if let updated = try await API.shared.updateMeChecked(fields) {
                    app.applyMyProfileUser(updated)
                } else {
                    app.applyMyProfileFields(fields)
                }
                busy = false
                app.show(Tr("星言号已更新"))
                dismiss()
            } catch {
                busy = false
                err = (error as? LocalizedError)?.errorDescription ?? "改不了，稍后再试"
            }
        }
    }
}

import SwiftUI
import UIKit

struct MomentSystemShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(
            activityItems: items,
            applicationActivities: nil
        )
    }

    func updateUIViewController(_ controller: UIActivityViewController,
                                context: Context) {}
}

/// Editing and visibility are saved as an update to the existing moment, so
/// likes, comments and the original timeline position stay attached.
struct MomentEditSheet: View {
    let moment: Moment
    let onSaved: (Moment) -> Void

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var content = ""
    @State private var location = ""
    @State private var visibility = "public"
    @State private var visibleTo: Set<String> = []
    @State private var hiddenFrom: Set<String> = []
    @State private var showVisibilityChoices = true
    @State private var nearbyVisible = false
    @State private var nearbyLat: Double?
    @State private var nearbyLng: Double?
    @State private var nearbyLocating = false
    @State private var showLocation = false
    @State private var showPeople = false
    @State private var peopleMode = "partial"
    @State private var saving = false
    @State private var errorText = ""
    @StateObject private var locator = NearbyLocator()
    @State private var nearbyTask: Task<Void, Never>?

    private var mediaCount: Int {
        (moment.images ?? []).count + ((moment.video ?? "").isEmpty ? 0 : 1)
    }

    private var canSave: Bool {
        !saving
            && !nearbyLocating
            && (!nearbyVisible || nearbyLat != nil || moment.nearbyVisible == true)
            && (!content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || mediaCount > 0)
            && (visibility != "partial" || !visibleTo.isEmpty)
    }

    private var visibilityTitle: String {
        switch visibility {
        case "private": return Tr("仅自己")
        case "partial": return Tr("部分可见")
        case "exclude": return Tr("不给谁看")
        default: return Tr("公开")
        }
    }

    private var selectedPeopleValue: String {
        if visibility == "partial" {
            return visibleTo.isEmpty ? Tr("选择好友") : "\(visibleTo.count) 人可见"
        }
        if visibility == "exclude" {
            return hiddenFrom.isEmpty ? Tr("选择好友") : "\(hiddenFrom.count) 人不可见"
        }
        return ""
    }

    var body: some View {
        ZStack {
            C.pageBg.ignoresSafeArea()
            VStack(spacing: 0) {
                NavBar(title: Tr("编辑动态"), back: { dismiss() }) {
                    Button {
                        Task { await save() }
                    } label: {
                        Text(saving ? Tr("保存中…") : Tr("完成"))
                            .font(pf(15, .semibold))
                            .foregroundStyle(canSave ? C.green : C.subLabel)
                            .frame(minWidth: 54, minHeight: 40)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!canSave)
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if !errorText.isEmpty {
                            HStack(spacing: 9) {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .foregroundStyle(C.red)
                                Text(errorText)
                                    .font(pf(13))
                                    .foregroundStyle(C.label)
                                Spacer(minLength: 0)
                            }
                            .padding(12)
                            .background(
                                C.red.opacity(0.08),
                                in: RoundedRectangle(
                                    cornerRadius: 13,
                                    style: .continuous
                                )
                            )
                        }

                        textCard
                        mediaSummaryCard
                        settingsCard
                        Text(Tr("编辑后会保留原来的点赞和评论，并同步更新到所有设备。"))
                            .font(pf(12))
                            .foregroundStyle(C.subLabel)
                            .padding(.horizontal, 5)
                    }
                    .frame(maxWidth: 620)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, max(28, L.safeBottom + 16))
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .sheet(isPresented: $showLocation) {
            PlacePickerSheet(text: $location)
        }
        .sheet(isPresented: $showPeople) {
            peoplePicker
        }
        .onAppear {
            content = moment.content ?? ""
            location = moment.location ?? ""
            visibility = moment.visibility ?? "public"
            visibleTo = Set(moment.visibleTo ?? [])
            hiddenFrom = Set(moment.hiddenFrom ?? [])
            nearbyVisible = moment.nearbyVisible == true
            nearbyLat = nil
            nearbyLng = nil
        }
        .onDisappear {
            nearbyTask?.cancel()
            locator.stop()
        }
        .presentationDragIndicator(.visible)
    }

    private var textCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextEditor(text: $content)
                .font(pf(17))
                .lineSpacing(4)
                .frame(minHeight: 138)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .scrollContentBackground(.hidden)
                .background(Color.clear)
                .onChange(of: content) { value in
                    if value.count > 1000 {
                        content = String(value.prefix(1000))
                    }
                }
            HairLine(inset: 14)
            HStack {
                Spacer(minLength: 0)
                Text("\(content.count)/1000")
                    .font(pf(11.5, .medium))
                    .foregroundStyle(
                        content.count >= 980 ? C.red : C.subLabel
                    )
                    .monospacedDigit()
            }
            .padding(.horizontal, 15)
            .frame(height: 34)
        }
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.5)
        }
    }

    @ViewBuilder
    private var mediaSummaryCard: some View {
        if mediaCount > 0 {
            HStack(spacing: 11) {
                if let first = moment.images?.first, !first.isEmpty {
                    RemoteImage(path: first, icon: "photo", maxSide: 180)
                        .frame(width: 54, height: 54)
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                        )
                } else {
                    Image(systemName: "video.fill")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(C.label.opacity(0.82))
                        .frame(width: 54, height: 54)
                        .background(
                            C.searchBg,
                            in: RoundedRectangle(
                                cornerRadius: 10,
                                style: .continuous
                            )
                        )
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(
                        moment.video?.isEmpty == false
                            ? Tr("视频会保留不变")
                            : Tr("图片会保留不变")
                    )
                    .font(pf(15, .medium))
                    .foregroundStyle(C.label)
                    Text(
                        mediaCount == 1
                            ? Tr("当前有 1 项媒体")
                            : Tr("当前有") + " \(mediaCount) " + Tr("项媒体")
                    )
                    .font(pf(12))
                    .foregroundStyle(C.subLabel)
                }
                Spacer(minLength: 0)
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(C.green.opacity(0.78))
            }
            .padding(12)
            .background(cardSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(C.hairline.opacity(0.72), lineWidth: 0.5)
            }
        }
    }

    private var settingsCard: some View {
        VStack(spacing: 0) {
            settingRow(
                icon: "location",
                title: Tr("所在位置"),
                value: location.isEmpty ? Tr("不显示位置") : location
            ) {
                showLocation = true
            }

            HairLine(inset: 52)
            VStack(spacing: 0) {
                settingRow(
                    icon: "eye",
                    title: Tr("谁可以看"),
                    value: visibilityTitle
                ) {
                    withAnimation(.easeOut(duration: 0.18)) {
                        showVisibilityChoices.toggle()
                    }
                }
                if showVisibilityChoices {
                    visibilityChoices
                }
            }

            HairLine(inset: 52)
            if visibility == "partial" || visibility == "exclude" {
                settingRow(
                    icon: "person.2",
                    title: visibility == "partial"
                        ? Tr("选择可见好友")
                        : Tr("选择不可见好友"),
                    value: selectedPeopleValue
                ) {
                    peopleMode = visibility
                    showPeople = true
                }
                HairLine(inset: 52)
            }

            nearbyRow
        }
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.5)
        }
    }

    private var visibilityChoices: some View {
        VStack(spacing: 0) {
            visibilityChoice("public", Tr("公开"), Tr("所有好友可见"), "globe.asia.australia.fill")
            visibilityChoice("private", Tr("私密"), Tr("仅自己可见"), "lock.fill")
            visibilityChoice("partial", Tr("部分可见"), Tr("只给选中的人看"), "person.2.fill")
            visibilityChoice("exclude", Tr("不给谁看"), Tr("选中的人看不到"), "person.crop.circle.badge.xmark")
        }
        .background(Color.primary.opacity(scheme == .dark ? 0.025 : 0.018))
    }

    private func visibilityChoice(_ key: String, _ title: String,
                                 _ detail: String, _ symbol: String) -> some View {
        Button {
            visibility = key
            if key != "public" { setNearby(false) }
            if key == "partial" || key == "exclude" {
                peopleMode = key
                showPeople = true
            }
            SystemHaptics.selection()
        } label: {
            HStack(spacing: 11) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(visibility == key ? C.green : C.subLabel)
                    .frame(width: 28, height: 28)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(pf(14.5, .medium))
                        .foregroundStyle(C.label)
                    Text(detail)
                        .font(pf(11.5))
                        .foregroundStyle(C.subLabel)
                }
                Spacer(minLength: 0)
                if visibility == key {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(C.green)
                }
            }
            .padding(.horizontal, 15)
            .frame(height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var nearbyRow: some View {
        Toggle(isOn: Binding(
            get: { nearbyVisible },
            set: { setNearby($0) }
        )) {
            HStack(spacing: 10) {
                Image(systemName: nearbyVisible ? "location.fill" : "location")
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(C.label.opacity(0.86))
                    .frame(width: 28, height: 28)
                    .background(
                        Color.primary.opacity(scheme == .dark ? 0.055 : 0.045),
                        in: RoundedRectangle(
                            cornerRadius: 8,
                            style: .continuous
                        )
                    )
                VStack(alignment: .leading, spacing: 1) {
                    Text(Tr("附近"))
                        .font(pf(15.5))
                        .foregroundStyle(C.label)
                    Text(
                        nearbyLocating
                            ? Tr("正在确认当前位置…")
                            : (visibility != "public"
                                ? Tr("附近动态需要使用公开范围")
                                : (nearbyVisible
                                    ? Tr("会出现在附近海边")
                                    : Tr("关闭后不会出现在附近动态"))
                    )
                    .font(pf(11.5))
                    .foregroundStyle(C.subLabel)
                }
                Spacer(minLength: 0)
            }
        }
        .toggleStyle(SwitchToggleStyle(tint: C.green))
        .disabled(nearbyLocating || saving || visibility != "public")
        .padding(.horizontal, 14)
        .frame(minHeight: 58)
    }

    private func settingRow(icon: String, title: String, value: String,
                            tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 14.5, weight: .medium))
                    .foregroundStyle(C.label.opacity(0.86))
                    .frame(width: 28, height: 28)
                    .background(
                        Color.primary.opacity(scheme == .dark ? 0.055 : 0.045),
                        in: RoundedRectangle(
                            cornerRadius: 8,
                            style: .continuous
                        )
                    )
                Text(title)
                    .font(pf(15.5))
                    .foregroundStyle(C.label)
                Spacer(minLength: 8)
                if !value.isEmpty {
                    Text(value)
                        .font(pf(13.5))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(C.subLabel.opacity(0.56))
            }
            .padding(.horizontal, 14)
            .frame(height: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var peoplePicker: some View {
        NavigationStack {
            List(app.contacts) { user in
                let selected = peopleMode == "partial"
                    ? visibleTo.contains(user.id)
                    : hiddenFrom.contains(user.id)
                Button {
                    if peopleMode == "partial" {
                        if visibleTo.contains(user.id) {
                            visibleTo.remove(user.id)
                        } else {
                            visibleTo.insert(user.id)
                        }
                    } else {
                        if hiddenFrom.contains(user.id) {
                            hiddenFrom.remove(user.id)
                        } else {
                            hiddenFrom.insert(user.id)
                        }
                    }
                } label: {
                    HStack(spacing: 12) {
                        Avatar(
                            path: user.avatarPath,
                            size: 38,
                            radius: 7,
                            fallbackName: user.name
                        )
                        Text(user.name)
                            .font(pf(15.5))
                            .foregroundStyle(C.label)
                        Spacer(minLength: 0)
                        Image(systemName: selected
                              ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(selected ? C.green : C.subLabel)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .navigationTitle(
                peopleMode == "partial"
                    ? Tr("选择可见的好友")
                    : Tr("选择不看的好友")
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Tr("好了")) { showPeople = false }
                }
            }
        }
    }

    private var cardSurface: Color {
        Color.dyn(0xFFFFFF, 0x111111)
    }

    private func setNearby(_ enabled: Bool) {
        nearbyTask?.cancel()
        nearbyTask = nil
        locator.stop()
        guard enabled else {
            nearbyVisible = false
            nearbyLocating = false
            nearbyLat = nil
            nearbyLng = nil
            return
        }
        guard visibility == "public" else {
            nearbyVisible = false
            app.show(Tr("附近动态会按公开范围展示"))
            return
        }
        nearbyVisible = true
        nearbyLocating = true
        locator.start()
        nearbyTask = Task { @MainActor in
            for _ in 0..<42 {
                if Task.isCancelled || !nearbyVisible { return }
                if let lat = locator.lat, let lng = locator.lng {
                    nearbyLat = lat
                    nearbyLng = lng
                    nearbyLocating = false
                    locator.stop()
                    return
                }
                if locator.denied { break }
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            guard !Task.isCancelled, nearbyVisible else { return }
            nearbyVisible = false
            nearbyLocating = false
            locator.stop()
            app.show(
                locator.denied
                    ? Tr("未开启定位权限，未开启附近")
                    : Tr("暂时没有拿到位置，未开启附近")
            )
        }
    }

    @MainActor
    private func save() async {
        guard canSave else { return }
        saving = true
        errorText = ""
        let result = await API.shared.editMoment(
            id: moment.id,
            content: content,
            location: location,
            visibility: visibility,
            visibleTo: visibility == "partial" ? Array(visibleTo) : [],
            hiddenFrom: visibility == "exclude" ? Array(hiddenFrom) : [],
            nearbyVisible: nearbyVisible,
            nearbyLat: nearbyLat,
            nearbyLng: nearbyLng
        )
        if let error = result.error {
            errorText = error
            saving = false
            return
        }
        let updated = result.moment ?? {
            var value = moment
            value.content = content
            value.location = location
            value.visibility = visibility
            value.visibleTo = visibility == "partial"
                ? Array(visibleTo) : []
            value.hiddenFrom = visibility == "exclude"
                ? Array(hiddenFrom) : []
            value.nearbyVisible = nearbyVisible
            return value
        }()
        onSaved(updated)
        app.show(Tr("已保存"))
        saving = false
        dismiss()
    }
}

struct MomentReportSheet: View {
    let momentId: String
    let authorId: String
    var commentId = ""
    var evidence = ""

    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var reason = ""
    @State private var detail = ""
    @State private var sending = false

    private let reasons = [
        "骚扰或垃圾信息",
        "虚假或误导内容",
        "不当或令人不适的内容",
        "侵犯隐私",
        "其他"
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(
                        commentId.isEmpty
                            ? Tr("选择举报这条动态的原因")
                            : Tr("选择举报这条评论的原因")
                    )
                    .font(pf(16, .semibold))
                    .foregroundStyle(C.label)

                    VStack(spacing: 0) {
                        ForEach(Array(reasons.enumerated()), id: \.offset) {
                            index, item in
                            Button {
                                reason = item
                            } label: {
                                HStack(spacing: 11) {
                                    Text(Tr(item))
                                        .font(pf(15))
                                        .foregroundStyle(C.label)
                                    Spacer(minLength: 0)
                                    Image(systemName: reason == item
                                          ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(
                                            reason == item ? C.green : C.subLabel
                                        )
                                }
                                .padding(.horizontal, 14)
                                .frame(height: 48)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if index < reasons.count - 1 {
                                HairLine(inset: 14)
                            }
                        }
                    }
                    .background(
                        Color.dyn(0xFFFFFF, 0x111111),
                        in: RoundedRectangle(
                            cornerRadius: 15,
                            style: .continuous
                        )
                    )

                    ZStack(alignment: .topLeading) {
                        if detail.isEmpty {
                            Text(Tr("补充说明（可选）"))
                                .font(pf(14))
                                .foregroundStyle(C.subLabel.opacity(0.72))
                                .padding(.horizontal, 14)
                                .padding(.top, 12)
                        }
                        TextEditor(text: $detail)
                            .font(pf(14.5))
                            .frame(minHeight: 96)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .scrollContentBackground(.hidden)
                    }
                    .background(
                        Color.dyn(0xFFFFFF, 0x111111),
                        in: RoundedRectangle(
                            cornerRadius: 15,
                            style: .continuous
                        )
                    )
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
            }
            .background(C.pageBg.ignoresSafeArea())
            .navigationTitle(Tr("举报"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(Tr("取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(sending ? Tr("提交中…") : Tr("提交")) {
                        Task { await submit() }
                    }
                    .disabled(reason.isEmpty || sending)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    @MainActor
    private func submit() async {
        guard !reason.isEmpty else { return }
        sending = true
        let text = detail.trimmingCharacters(in: .whitespacesAndNewlines)
        let evidenceText = evidence.isEmpty ? text : evidence
        if let error = await API.shared.reportMoment(
            momentId: momentId,
            authorId: authorId,
            reason: reason,
            content: text.isEmpty ? evidenceText : text,
            commentId: commentId
        ) {
            app.show(error)
        } else {
            app.show(Tr("举报已提交，我们会尽快处理"))
            dismiss()
        }
        sending = false
    }
}

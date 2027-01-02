import SwiftUI
import WebRTC

struct CallOverlay: View {
    @ObservedObject private var call = CallCenter.shared

    var body: some View {
        Group {
            if call.phase != .idle {
                if call.minimized {
                    CallMiniWindow()
                        .transition(
                            .scale(scale: 0.86, anchor: .top)
                                .combined(with: .opacity)
                        )
                        .zIndex(999)
                } else {
                    CallView()
                        .transition(.opacity)
                        .zIndex(999)
                }
            }
        }
        .animation(
            .spring(response: 0.34, dampingFraction: 0.86),
            value: call.minimized
        )
        .animation(.easeOut(duration: 0.18), value: call.phase != .idle)
    }
}

struct CallDialogOverlay: View {
    @ObservedObject private var call = CallCenter.shared

    var body: some View {
        ZStack {
            if let d = call.dialog {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .onTapGesture { call.dismissDialog() }

                VStack(spacing: 0) {
                    VStack(spacing: 6) {
                        Text(d.title)
                            .font(pf(16, .medium))
                            .foregroundColor(C.chatTimeInk)
                            .multilineTextAlignment(.center)
                        if !d.detail.isEmpty {
                            Text(d.detail)
                                .font(pf(13))
                                .foregroundColor(C.chatTimeInk.opacity(0.75))
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 22)
                    .padding(.bottom, 18)

                    Rectangle()
                        .fill(C.chatTimeInk.opacity(0.18))
                        .frame(height: 0.5)

                    Button {
                        call.dismissDialog()
                    } label: {
                        Text(d.okText)
                            .font(pf(16, .medium))
                            .foregroundColor(C.chatTimeInk)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                    }
                    .buttonStyle(.plain)
                }
                .frame(width: 268)
                .background(
                    RoundedRectangle(cornerRadius: max(12, L.o("chatTimeRadius", 4) + 8), style: .continuous)
                        .fill(C.chatTimeBg)
                )
                .transition(.scale(scale: 0.94).combined(with: .opacity))
                .zIndex(1000)
            }
        }
        .zIndex(1000)
        .animation(.easeOut(duration: 0.16), value: call.dialog)
    }
}

private enum CallControlRole {
    case glass
    case active
    case destructive
    case accept

    var ink: Color {
        switch self {
        case .active: return .black
        case .glass, .destructive, .accept: return .white
        }
    }

    var labelInk: Color {
        switch self {
        case .active: return .white.opacity(0.94)
        case .glass: return .white.opacity(0.78)
        case .destructive, .accept: return .white.opacity(0.88)
        }
    }

    var baseFill: Color {
        switch self {
        case .glass:
            return Color.black.opacity(0.18)
        case .active:
            return Color.white.opacity(0.90)
        case .destructive:
            return Color(uiColor: .systemRed).opacity(0.94)
        case .accept:
            return Color(uiColor: .systemGreen).opacity(0.92)
        }
    }

    var glassTint: Color {
        switch self {
        case .glass:
            return Color.black.opacity(0.14)
        case .active:
            return Color.white.opacity(0.94)
        case .destructive:
            return Color(uiColor: .systemRed).opacity(0.82)
        case .accept:
            return Color(uiColor: .systemGreen).opacity(0.82)
        }
    }

    var veilStrength: Double {
        switch self {
        case .glass: return 0.14
        case .active: return 0.72
        case .destructive, .accept: return 0.80
        }
    }

    var clearGlass: Bool { self == .glass }

    var edge: Color {
        switch self {
        case .glass:
            return Color.white.opacity(0.14)
        case .active:
            return Color.white.opacity(0.72)
        case .destructive, .accept:
            return Color.white.opacity(0.26)
        }
    }

    var shadowOpacity: Double {
        switch self {
        case .glass: return 0.18
        case .active: return 0.24
        case .destructive, .accept: return 0.26
        }
    }
}

private struct CallControlCircleBackground: View {
    let role: CallControlRole
    let size: CGFloat
    var elevated = true

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            Circle().fill(role.baseFill)
            if !reduceTransparency {
                NativeMediaGlassSurface(
                    shape: AnyShape(Circle()),
                    interactive: true,
                    showsEdge: true,
                    clear: role.clearGlass,
                    tint: role.glassTint,
                    veilStrength: role.veilStrength
                )
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay {
            Circle().stroke(role.edge, lineWidth: 0.6)
        }
        .shadow(
            color: Color.black.opacity(
                elevated ? role.shadowOpacity : role.shadowOpacity * 0.62
            ),
            radius: elevated ? 8 : 4,
            y: elevated ? 4 : 2
        )
    }
}

private struct CallControlCapsuleBackground: View {
    let role: CallControlRole

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            Capsule(style: .continuous).fill(role.baseFill)
            if !reduceTransparency {
                NativeMediaGlassSurface(
                    shape: AnyShape(Capsule(style: .continuous)),
                    interactive: true,
                    showsEdge: true,
                    clear: role.clearGlass,
                    tint: role.glassTint,
                    veilStrength: role.veilStrength
                )
            }
        }
        .clipShape(Capsule(style: .continuous))
        .overlay {
            Capsule(style: .continuous).stroke(role.edge, lineWidth: 0.55)
        }
    }
}

private struct CallControlPressStyle: ButtonStyle {
    var scale: CGFloat = 0.92

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? scale : 1
            )
            .brightness(configuration.isPressed ? 0.035 : 0)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(
                reduceMotion
                    ? nil
                    : .interactiveSpring(
                        response: 0.28,
                        dampingFraction: 0.72,
                        blendDuration: 0.02
                    ),
                value: configuration.isPressed
            )
    }
}

struct CallView: View {
    @ObservedObject private var call = CallCenter.shared

    @EnvironmentObject var app: AppState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct CallMsgBanner: Equatable {
        var chatId: String
        var name: String
        var text: String
    }
    @State private var msgBanner: CallMsgBanner? = nil
    @State private var bannerTask: Task<Void, Never>? = nil

    @State private var lastMsgSeen: [String: String] = [:]
    @State private var showInvite = false

    @State private var pipX: CGFloat? = nil
    @State private var pipY: CGFloat? = nil
    @State private var pipDrag: CGSize = .zero

    @State private var showReplies = false

    @State private var audioDevices: [CallAudioRoute] = []
    @State private var showAudioDevices = false
    @State private var showMicAlert = false

    private var blurRadius: CGFloat { UIConfig.num("callBackdropBlur", 60) }
    private var tint: CGFloat { UIConfig.num("callGlassTint", 0.45) }

    private var bgPath: String {
        let v = effectiveGlobalChatBackground(app.me?.chatBackground)
        if v.isEmpty || v == "auto" {
            let def = app.defaultChatBackground
            return effectiveDefaultChatBackground(def)
        }
        return v
    }

    var body: some View {
        ZStack {
            backdrop

            callSurface

            VStack(spacing: 0) {
                topBar
                if let b = msgBanner { msgBannerView(b) }
                Spacer(minLength: 0)

                if micUnavailable { micBanner }
                bottomBar
            }
        }
        .animation(.easeInOut(duration: 0.2), value: call.phase)
        .animation(.easeInOut(duration: 0.2), value: call.isVideo)
        .sheet(isPresented: $showInvite) {
            inviteSheet
        }

        .confirmationDialog(Tr("拒绝并回复"), isPresented: $showReplies, titleVisibility: .visible) {
            Button(Tr("在忙，稍后联系你")) { call.reject(withReply: "在忙，稍后联系你") }
            Button(Tr("不方便接听，稍后回你")) { call.reject(withReply: "不方便接听，稍后回你") }
            Button(Tr("在开车，晚点回你")) { call.reject(withReply: "在开车，晚点回你") }
            Button(Tr("取消"), role: .cancel) { }
        }

        .confirmationDialog(Tr("声音输出") + "（" + call.currentAudioDeviceName + "）",
                            isPresented: $showAudioDevices, titleVisibility: .visible) {
            ForEach(audioDevices) { d in
                Button((d.name == call.currentAudioDeviceName ? "✓ " : "") + d.name) {
                    call.selectAudioDevice(d)
                }
            }
            Button(Tr("取消"), role: .cancel) { }
        }
        .alert(Tr("麦克风没有开启"), isPresented: $showMicAlert) {
            Button(Tr("去设置")) { call.openMicSettings() }
            Button(Tr("继续通话"), role: .cancel) { }
        } message: {
            Text(Tr("对方现在听不到你的声音。请在系统设置里允许麦克风，或检查是否被其他通话占用。"))
        }
        .onChange(of: micUnavailable) { blocked in
            if blocked, call.phase != .idle { showMicAlert = true }
        }

        .task(id: call.callId) {

            VideoBlur.shared.onAutoOff = { msg in app.show(msg) }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                if Task.isCancelled { break }
                scanNewMessages()
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear {

            DispatchQueue.main.async {
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil, from: nil, for: nil
                )
                if micUnavailable, call.phase != .idle { showMicAlert = true }
            }
        }
    }

    @ViewBuilder
    private var callSurface: some View {
        Group {
            if call.isGroupCall {
                groupLayer
            } else if call.isVideo && call.phase == .active {
                videoLayer
            } else {
                avatarLayer
            }
        }
        .transition(.opacity)
    }

    private var micUnavailable: Bool {
        guard !call.muted else { return false }
        return call.micBlocked
    }

    private func scanNewMessages() {
        switch call.phase {
        case .idle: return
        default: break
        }
        let mine = app.me?.id ?? ""
        for c in app.chats {
            guard let lm = c.lastMessage, let mid = lm.id, !mid.isEmpty else { continue }
            let sender = lm.senderId ?? ""
            if sender == mine || sender.isEmpty { lastMsgSeen[c.id] = mid; continue }
            let old = lastMsgSeen[c.id]
            lastMsgSeen[c.id] = mid
            guard let old = old, old != mid else { continue }
            if c.muted == true { continue }
            let t = (lm.preview ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            showBanner(chatId: c.id, name: c.title ?? Tr("新消息"),
                       text: t.isEmpty ? Tr("[新消息]") : t)
            return
        }
    }

    private func showBanner(chatId: String, name: String, text: String) {
        withAnimation(.easeOut(duration: 0.18)) {
            msgBanner = CallMsgBanner(chatId: chatId, name: name, text: String(text.prefix(30)))
        }
        bannerTask?.cancel()
        bannerTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            if !Task.isCancelled { withAnimation(.easeOut(duration: 0.18)) { msgBanner = nil } }
        }
    }

    private func msgBannerView(_ b: CallMsgBanner) -> some View {
        Button {
            msgBanner = nil
            call.minimize()
            if let c = app.chats.first(where: { $0.id == b.chatId }) { app.openChatViaList(c) }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: "message.fill").font(.system(size: 12, weight: .semibold))
                Text(b.name).font(pf(13, .medium)).lineLimit(1)
                Text(b.text).font(pf(13)).lineLimit(1).foregroundColor(.white.opacity(0.82))
                Spacer(minLength: 0)
            }
            .foregroundColor(.white)
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(Capsule().fill(Color.black.opacity(0.55)))
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private var backdrop: some View {
        ZStack {
            Color(hex: 0x0B100E)

            if !call.peerAvatar.isEmpty {
                RemoteImage(path: call.peerAvatar)
                    .blur(radius: blurRadius)
                    .scaleEffect(1.35)
            } else if !bgPath.isEmpty {
                RemoteImage(path: bgPath)
                    .blur(radius: blurRadius)
                    .scaleEffect(1.25)
            }
            LinearGradient(
                colors: [
                    Color(hex: 0x07100C).opacity(0.78),
                    Color(hex: 0x101814).opacity(tint),
                    Color.black.opacity(0.82)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [
                    OrbitTheme.jade.opacity(0.16),
                    OrbitTheme.jade.opacity(0.035),
                    Color.clear
                ],
                center: UnitPoint(x: 0.5, y: 0.30),
                startRadius: 4,
                endRadius: 250
            )
        }
        .ignoresSafeArea()
    }

    private var avatarLayer: some View {
        VStack(spacing: 0) {

            Spacer().frame(height: max(58, 154 - L.safeTop))
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.06))
                    .frame(width: 116, height: 116)
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
                    .frame(width: 106, height: 106)
                Avatar(
                    path: call.peerAvatar,
                    size: 96,
                    radius: 48,
                    circle: true
                )
                    .overlay {
                        Circle()
                            .stroke(
                                Color.white.opacity(0.24),
                                lineWidth: 0.9
                            )
                    }
                    .shadow(color: Color.black.opacity(0.38), radius: 16, y: 8)
            }
            Text(call.peerName)
                .font(pfExact(24, .semibold))
                .foregroundColor(.white)
                .padding(.top, 14)
            HStack(spacing: 6) {
                if call.phase == .active {
                    Circle()
                        .fill(OrbitTheme.jade)
                        .frame(width: 6, height: 6)
                }
                Text(call.phase == .active
                     ? "\(callModeText) · \(statusText)"
                     : statusText)
                    .font(pfExact(13, .medium))
                    .foregroundColor(.white.opacity(0.78))
            }
            .padding(.horizontal, 11)
            .frame(height: 30)
            .background(Color.black.opacity(0.24), in: Capsule())
            .overlay {
                Capsule()
                    .stroke(Color.white.opacity(0.10), lineWidth: 0.6)
            }
            .padding(.top, 7)
            .opacity(call.phase == .outgoing ? 0 : 1)
            if call.phase == .outgoing {

                if let err = call.errorText, !err.isEmpty {
                    Text(UiLanguageText(err))
                        .font(pfExact(15, .medium))
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .padding(.top, 6)
                } else {

                    Text(Tr("正在等待对方接听…"))
                        .font(pfExact(13.5, .medium))
                        .foregroundColor(.white.opacity(0.64))
                        .padding(.top, 6)
                }
            }
            if !hintText.isEmpty {
                Text(hintText)
                    .font(pfExact(14))
                    .foregroundColor(.white.opacity(0.58))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.top, 20)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private var videoLayer: some View {
        ZStack {
            VideoSurface(track: call.remoteVideo)
                .ignoresSafeArea()

            if call.remoteVideo == nil {
                videoPlaceholder
            }

            LinearGradient(
                colors: [
                    Color.black.opacity(0.42),
                    Color.black.opacity(0.10),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(maxHeight: .infinity, alignment: .top)
            .ignoresSafeArea()
            .allowsHitTesting(false)

            LinearGradient(
                colors: [
                    Color.clear,
                    Color.black.opacity(0.16),
                    Color.black.opacity(0.58)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(maxHeight: .infinity, alignment: .bottom)
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(call.peerName)
                            .font(pfExact(18, .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        HStack(spacing: 6) {
                            Text(callModeText)
                                .font(pfExact(12.5, .medium))
                            Circle()
                                .fill(Color.white.opacity(0.44))
                                .frame(width: 3, height: 3)
                            Text(statusText)
                                .font(pfExact(12.5))
                        }
                        .foregroundColor(.white.opacity(0.74))
                    }
                    .shadow(color: .black.opacity(0.42), radius: 5, y: 1)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, L.navH + 30)
                Spacer()
            }

            GeometryReader { geo in
                let w: CGFloat = 118
                let h: CGFloat = 164
                let maxX = max(12, geo.size.width - w - 16)
                let minY: CGFloat = 82
                let maxY = max(minY, geo.size.height - h - 196)
                let homeX = geo.size.width - w - 16
                let homeY = minY
                let x = min(max((pipX ?? homeX) + pipDrag.width, 12), maxX)
                let y = min(max((pipY ?? homeY) + pipDrag.height, minY), maxY)
                pipBody(w: w, h: h)
                    .position(x: x + w / 2, y: y + h / 2)
                    .gesture(
                        DragGesture(minimumDistance: 5)
                            .onChanged { v in pipDrag = v.translation }
                            .onEnded { v in
                                let nx = (pipX ?? homeX) + v.translation.width
                                let ny = (pipY ?? homeY) + v.translation.height
                                pipX = nx + w / 2 < geo.size.width / 2 ? 12 : maxX
                                pipY = min(max(ny, minY), maxY)
                                pipDrag = .zero
                            }
                    )
            }
        }
    }

    private var videoPlaceholder: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.07))
                    .frame(width: 128, height: 128)
                Avatar(
                    path: call.peerAvatar,
                    size: 104,
                    radius: 52,
                    circle: true
                )
                .overlay {
                    Circle()
                        .stroke(Color.white.opacity(0.22), lineWidth: 0.8)
                }
            }
            if !call.peerCameraOff {
                ProgressView()
                    .tint(.white)
            }
            Text(call.peerCameraOff ? Tr("对方已关闭摄像头") : Tr("正在连接画面…"))
                .font(pfExact(13.5, .medium))
                .foregroundColor(.white.opacity(0.74))
        }
        .shadow(color: .black.opacity(0.38), radius: 18, y: 8)
    }

    private func pipBody(w: CGFloat, h: CGFloat) -> some View {
        VideoSurface(track: call.localVideo)
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
            .stroke(Color.white.opacity(0.22), lineWidth: 0.8))

        .overlay {
            if call.cameraOff {
                ZStack {
                    Color.black.opacity(0.76)
                    Image(systemName: "video.slash.fill")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundColor(.white.opacity(0.9))
                }
            }
        }
        .overlay(alignment: .topLeading) {
            Text(Tr("你"))
                .font(pfExact(10.5, .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .frame(height: 22)
                .background(Color.black.opacity(0.34), in: Capsule())
                .padding(7)
        }
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "arrow.triangle.2.circlepath.camera")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 30, height: 30)
                .background(Color.black.opacity(0.38), in: Circle())
                .padding(7)
        }
        .shadow(color: .black.opacity(0.36), radius: 14, y: 7)
        .contentShape(Rectangle())
        .onTapGesture { call.flipCamera() }
    }

    private var groupLayer: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 760
            let horizontal = max(16, min(24, geo.size.width * 0.05))
            let liveLevel = CGFloat(
                min(
                    1,
                    max(
                        0,
                        call.speakerLevels.values.max() ?? 0
                    )
                )
            )
            ZStack {
                GroupVoiceRoomBackdrop(
                    accent: groupRoomAccent,
                    level: liveLevel,
                    reduceMotion: reduceMotion
                )
                ScrollView(showsIndicators: false) {
                    VStack(spacing: compact ? 11 : 15) {
                        groupRoomHeader(compact: compact)
                        groupMainStage(
                            member: groupFeaturedMember,
                            compact: compact
                        )
                        groupSeatGrid(compact: compact)
                    }
                    .padding(.horizontal, horizontal)
                    .padding(.top, L.safeTop + (compact ? 66 : 76))
                    .padding(
                        .bottom,
                        L.safeBottom + (compact ? 116 : 138)
                    )
                    .frame(maxWidth: .infinity, alignment: .top)
                }
            }
            .environment(\.colorScheme, .dark)
        }
    }

    private var groupRoomAccent: Color {
        call.isVideo
            ? Color(uiColor: .systemBlue)
            : Color(uiColor: .systemMint)
    }

    private var groupRoomKindText: String {
        call.isVideo ? Tr("视频房") : Tr("语音房")
    }

    private var groupFeaturedMember: GroupCallMember? {
        let active = call.roster.filter { !$0.muted }
        if let top = active.max(by: {
            (call.speakerLevels[$0.userId] ?? 0)
                < (call.speakerLevels[$1.userId] ?? 0)
        }), speakOn(top) {
            return top
        }
        return active.first ?? call.roster.first
    }

    private func isMe(_ member: GroupCallMember) -> Bool {
        let mine = app.me?.id ?? ""
        return !mine.isEmpty && member.userId == mine
    }

    private func groupRoomHeader(compact: Bool) -> some View {
        let liveLevel = CGFloat(
            min(
                1,
                max(0, call.speakerLevels.values.max() ?? 0)
            )
        )
        return HStack(spacing: 11) {
            ZStack {
                Image(systemName: call.isVideo ? "video.fill" : "waveform")
                    .font(
                        .system(
                            size: compact ? 14 : 15,
                            weight: .semibold
                        )
                    )
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(groupRoomAccent)
            }
            .frame(width: compact ? 36 : 40, height: compact ? 36 : 40)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Circle()),
                    interactive: false,
                    showsEdge: true,
                    clear: false,
                    tint: groupRoomAccent.opacity(0.16),
                    veilStrength: 0.22
                )
            }
            .shadow(
                color: groupRoomAccent.opacity(0.28),
                radius: 9,
                y: 3
            )

            VStack(alignment: .leading, spacing: 3) {
                Text(
                    call.groupTitle.isEmpty
                        ? groupRoomKindText
                        : call.groupTitle
                )
                .font(pfExact(compact ? 16.5 : 18, .semibold))
                .foregroundColor(.white)
                .lineLimit(1)

                HStack(spacing: 5) {
                    Text(groupRoomKindText)
                    Circle()
                        .fill(Color.white.opacity(0.36))
                        .frame(width: 3, height: 3)
                    Text("\(call.roster.count)/9 " + Tr("人在房内"))
                    Circle()
                        .fill(Color.white.opacity(0.36))
                        .frame(width: 3, height: 3)
                    Text(statusText)
                        .monospacedDigit()
                }
                .font(pfExact(11.5, .medium))
                .foregroundColor(.white.opacity(0.64))
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            if call.weakNet {
                HStack(spacing: 4) {
                    Image(systemName: "wifi.exclamationmark")
                    Text(Tr("重连中"))
                }
                .font(pfExact(10.5, .semibold))
                .foregroundColor(Color(hex: 0xFFD166))
                .padding(.horizontal, 8)
                .frame(height: 24)
                .background(
                    Color.black.opacity(0.26),
                    in: Capsule(style: .continuous)
                )
            } else if call.phase == .active {
                GroupVoiceLiveBars(
                    accent: groupRoomAccent,
                    level: liveLevel,
                    reduceMotion: reduceMotion
                )
                .frame(width: 30, height: 22)
                .padding(.horizontal, 7)
                .frame(height: 30)
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(
                            Capsule(style: .continuous)
                        ),
                        interactive: false,
                        showsEdge: true,
                        clear: false,
                        tint: groupRoomAccent.opacity(0.12),
                        veilStrength: 0.18
                    )
                }
            }
        }
        .padding(.leading, 11)
        .padding(.trailing, 10)
        .padding(.vertical, compact ? 9 : 11)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 24,
                        style: .continuous
                    )
                ),
                interactive: false,
                showsEdge: true,
                clear: false,
                tint: Color(hex: 0x171B22).opacity(0.58),
                veilStrength: 0.32
            )
        }
        .shadow(color: .black.opacity(0.26), radius: 18, y: 8)
    }

    @ViewBuilder
    private func groupMainStage(
        member: GroupCallMember?,
        compact: Bool
    ) -> some View {
        if let member {
            if call.isVideo {
                groupVideoStage(member: member, compact: compact)
            } else {
                groupVoiceStage(member: member, compact: compact)
            }
        } else {
            VStack(spacing: 10) {
                Image(systemName: "person.2.wave.2")
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.46))
                Text(Tr("等待成员加入房间"))
                    .font(pfExact(14, .medium))
                    .foregroundColor(.white.opacity(0.62))
            }
            .frame(maxWidth: .infinity)
            .frame(height: compact ? 118 : 148)
            .background(
                Color.white.opacity(0.045),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
        }
    }

    private func groupVoiceStage(
        member: GroupCallMember,
        compact: Bool
    ) -> some View {
        let speaking = speakOn(member)
        let level = CGFloat(
            min(1, max(0, call.speakerLevels[member.userId] ?? 0))
        )
        let bubbleSide: CGFloat = compact ? 106 : 126
        let avatarSide: CGFloat = compact ? 68 : 82
        return TimelineView(
            .animation(
                minimumInterval: 1.0 / 20.0,
                paused: reduceMotion
            )
        ) { timeline in
            let time = timeline.date
                .timeIntervalSinceReferenceDate
            let driftY = reduceMotion
                ? 0
                : CGFloat(sin(time * 0.88)) * (compact ? 4.0 : 5.8)
            let driftX = reduceMotion
                ? 0
                : CGFloat(cos(time * 0.63)) * 2.0
            let breath = speaking
                ? 1 + min(0.13, level * 0.24)
                : 1
            VStack(spacing: compact ? 7 : 9) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    groupRoomAccent.opacity(
                                        speaking ? 0.28 : 0.13
                                    ),
                                    groupRoomAccent.opacity(0.05),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 4,
                                endRadius: bubbleSide * 0.85
                            )
                        )
                        .frame(
                            width: bubbleSide + 82,
                            height: bubbleSide + 82
                        )
                        .scaleEffect(breath)

                    if speaking {
                        Circle()
                            .stroke(
                                groupRoomAccent.opacity(
                                    0.42 + level * 0.38
                                ),
                                lineWidth: 1.4
                            )
                            .frame(
                                width: bubbleSide
                                    + 18 + level * 24,
                                height: bubbleSide
                                    + 18 + level * 24
                            )
                            .opacity(0.78 - level * 0.34)
                    }

                    Circle()
                        .stroke(
                            Color.white.opacity(
                                speaking ? 0.22 : 0.13
                            ),
                            lineWidth: 0.7
                        )
                        .frame(
                            width: bubbleSide + 13,
                            height: bubbleSide + 13
                        )

                    GroupVoiceBubbleSurface(
                        accent: groupRoomAccent,
                        speaking: speaking,
                        level: level
                    )
                    .frame(width: bubbleSide, height: bubbleSide)

                    Avatar(
                        path: member.avatar,
                        size: avatarSide,
                        radius: avatarSide / 2,
                        circle: true
                    )
                    .overlay {
                        Circle()
                            .strokeBorder(
                                Color.white.opacity(0.34),
                                lineWidth: 0.85
                            )
                    }
                    .shadow(
                        color: .black.opacity(0.24),
                        radius: 9,
                        y: 4
                    )

                    if member.muted {
                        Image(systemName: "mic.slash.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 26, height: 26)
                            .background(
                                Color.black.opacity(0.58),
                                in: Circle()
                            )
                            .overlay {
                                Circle()
                                    .strokeBorder(
                                        Color.white.opacity(0.18),
                                        lineWidth: 0.5
                                    )
                            }
                            .offset(
                                x: bubbleSide * 0.34,
                                y: bubbleSide * 0.34
                            )
                    }
                }
                .frame(
                    width: bubbleSide + 78,
                    height: bubbleSide + 50
                )
                .offset(x: driftX, y: driftY)
                .scaleEffect(breath, anchor: .center)
                .animation(
                    reduceMotion
                        ? nil
                        : .easeOut(duration: 0.16),
                    value: level
                )

                Text(member.name.isEmpty ? Tr("成员") : member.name)
                    .font(pfExact(compact ? 16 : 18, .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .padding(.horizontal, 14)
                    .frame(height: 30)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(
                                Capsule(style: .continuous)
                            ),
                            interactive: false,
                            showsEdge: true,
                            clear: false,
                            tint: Color(hex: 0x161A20).opacity(0.56),
                            veilStrength: 0.24
                        )
                    }

                HStack(spacing: 5) {
                    if speaking {
                        GroupVoiceLiveBars(
                            accent: groupRoomAccent,
                            level: level,
                            reduceMotion: reduceMotion
                        )
                        .frame(width: 24, height: 14)
                    } else {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    Text(
                        speaking
                            ? Tr("正在发言")
                            : Tr("主麦位")
                    )
                }
                .font(pfExact(11.5, .medium))
                .foregroundColor(
                    speaking ? groupRoomAccent : .white.opacity(0.58)
                )
                .padding(.horizontal, 10)
                .frame(height: 24)
                .background(
                    (speaking
                        ? groupRoomAccent.opacity(0.12)
                        : Color.white.opacity(0.055)),
                    in: Capsule(style: .continuous)
                )
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(
                            speaking
                                ? groupRoomAccent.opacity(0.28)
                                : Color.white.opacity(0.08),
                            lineWidth: 0.55
                        )
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, compact ? 5 : 8)
            .padding(.bottom, compact ? 8 : 12)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        RoundedRectangle(
                            cornerRadius: 30,
                            style: .continuous
                        )
                    ),
                    interactive: false,
                    showsEdge: true,
                    clear: false,
                    tint: Color(hex: 0x131922).opacity(0.48),
                    veilStrength: 0.30
                )
            }
            .overlay {
                RoundedRectangle(
                    cornerRadius: 30,
                    style: .continuous
                )
                .strokeBorder(
                    speaking
                        ? groupRoomAccent.opacity(0.28)
                        : Color.white.opacity(0.075),
                    lineWidth: 0.7
                )
            }
            .shadow(
                color: speaking
                    ? groupRoomAccent.opacity(0.18)
                    : Color.black.opacity(0.26),
                radius: 22,
                y: 10
            )
        }
    }

    private func groupVideoStage(
        member: GroupCallMember,
        compact: Bool
    ) -> some View {
        let mine = isMe(member)
        let cameraOff = mine ? call.cameraOff : call.peerCameraOff
        let speaking = speakOn(member)
        let track = mine ? call.localVideo : call.remoteVideo
        let avatarSide: CGFloat = compact ? 62 : 76
        return ZStack(alignment: .bottomLeading) {
            if !cameraOff, let track {
                VideoSurface(track: track)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(hex: 0x111925).opacity(0.94),
                            Color(hex: 0x090C12).opacity(0.98)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    GroupVoiceBubbleSurface(
                        accent: groupRoomAccent,
                        speaking: speaking,
                        level: 0
                    )
                    .frame(
                        width: avatarSide + 26,
                        height: avatarSide + 26
                    )
                    .offset(y: -6)
                    Avatar(
                        path: member.avatar,
                        size: avatarSide,
                        radius: avatarSide / 2,
                        circle: true
                    )
                    .overlay {
                        Circle()
                        .strokeBorder(Color.white.opacity(0.20), lineWidth: 0.7)
                    }
                    .offset(y: -6)
                    Image(systemName: "video.slash.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(
                            Color.black.opacity(0.52),
                            in: Circle()
                        )
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    Color.white.opacity(0.18),
                                    lineWidth: 0.5
                                )
                        }
                        .offset(
                            x: avatarSide * 0.44,
                            y: 18
                        )
                }
            }

            LinearGradient(
                colors: [
                    Color.clear,
                    Color.black.opacity(0.16),
                    Color.black.opacity(0.72)
                ],
                startPoint: .center,
                endPoint: .bottom
            )

            HStack(spacing: 6) {
                Text(member.name.isEmpty ? Tr("成员") : member.name)
                    .font(pfExact(14, .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                if speaking {
                    Image(systemName: "waveform")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(groupRoomAccent)
                }
                if member.muted {
                    Image(systemName: "mic.slash.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                }
            }
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(
                        Capsule(style: .continuous)
                    ),
                    interactive: false,
                    showsEdge: true,
                    clear: false,
                    tint: Color.black.opacity(0.32),
                    veilStrength: 0.22
                )
            }
            .padding(12)
        }
        .frame(height: compact ? 146 : 192)
        .clipShape(
            RoundedRectangle(
                cornerRadius: 30,
                style: .continuous
            )
        )
        .overlay {
            RoundedRectangle(
                cornerRadius: 30,
                style: .continuous
            )
                .strokeBorder(
                    speaking
                        ? groupRoomAccent.opacity(0.76)
                        : Color.white.opacity(0.16),
                    lineWidth: speaking ? 1.7 : 0.8
                )
        }
        .shadow(
            color: speaking
                ? groupRoomAccent.opacity(0.24)
                : Color.black.opacity(0.28),
            radius: 22,
            y: 10
        )
    }

    private func groupSeatGrid(compact: Bool) -> some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 8),
            count: 3
        )
        return TimelineView(
            .animation(
                minimumInterval: 1.0 / 20.0,
                paused: reduceMotion
            )
        ) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            LazyVGrid(columns: columns, spacing: compact ? 2 : 5) {
                ForEach(0..<9, id: \.self) { index in
                    let angle = time * 0.78 + Double(index) * 0.92
                    let floatX = reduceMotion
                        ? 0
                        : CGFloat(cos(angle * 0.63)) * 1.5
                    let floatY = reduceMotion
                        ? 0
                        : CGFloat(sin(angle)) * (compact ? 3.6 : 4.5)
                    if index < call.roster.count {
                        groupSeat(
                            call.roster[index],
                            compact: compact,
                            floatX: floatX,
                            floatY: floatY
                        )
                    } else {
                        groupEmptySeat(
                            index: index,
                            compact: compact,
                            floatX: -floatX,
                            floatY: floatY * 0.78
                        )
                    }
                }
            }
        }
    }

    private func groupSeat(
        _ member: GroupCallMember,
        compact: Bool,
        floatX: CGFloat,
        floatY: CGFloat
    ) -> some View {
        let speaking = speakOn(member)
        let level = CGFloat(
            min(1, max(0, call.speakerLevels[member.userId] ?? 0))
        )
        let bubbleSide: CGFloat = compact ? 64 : 72
        let avatarSize: CGFloat = compact ? 36 : 41
        let breath = speaking
            ? 1 + min(0.12, level * 0.22)
            : 1
        let mine = isMe(member)
        let cameraOff = mine ? call.cameraOff : call.peerCameraOff
        let videoTrack = mine ? call.localVideo : call.remoteVideo
        return VStack(spacing: compact ? 4 : 6) {
            ZStack {
                if speaking {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    groupRoomAccent.opacity(0.26),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 2,
                                endRadius: bubbleSide * 0.78
                            )
                        )
                        .frame(
                            width: bubbleSide + 28,
                            height: bubbleSide + 28
                        )
                        .scaleEffect(breath)
                }

                GroupVoiceBubbleSurface(
                    accent: groupRoomAccent,
                    speaking: speaking,
                    level: level
                )
                .frame(width: bubbleSide, height: bubbleSide)

                Group {
                    if call.isVideo,
                       !cameraOff,
                       let videoTrack {
                        VideoSurface(track: videoTrack)
                            .frame(
                                width: bubbleSide - 12,
                                height: bubbleSide - 12
                            )
                            .clipShape(Circle())
                            .overlay {
                                Circle()
                                    .strokeBorder(
                                        Color.white.opacity(0.28),
                                        lineWidth: 0.65
                                    )
                            }
                    } else {
                        Avatar(
                            path: member.avatar,
                            size: avatarSize,
                            radius: avatarSize / 2,
                            circle: true
                        )
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    Color.white.opacity(0.28),
                                    lineWidth: 0.65
                                )
                        }
                    }
                }
                .shadow(
                    color: .black.opacity(0.20),
                    radius: 6,
                    y: 3
                )

                if speaking {
                    Circle()
                        .stroke(
                            groupRoomAccent.opacity(
                                0.82 + level * 0.14
                            ),
                            lineWidth: 1.65
                        )
                        .frame(
                            width: bubbleSide + 5 + level * 8,
                            height: bubbleSide + 5 + level * 8
                        )
                        .opacity(0.88 - level * 0.22)
                }
                if member.muted {
                    Image(systemName: "mic.slash.fill")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 19, height: 19)
                        .background(Color.black.opacity(0.62), in: Circle())
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    Color.white.opacity(0.14),
                                    lineWidth: 0.45
                                )
                        }
                        .offset(
                            x: bubbleSide * 0.31,
                            y: bubbleSide * 0.31
                        )
                }
                if call.isVideo && cameraOff {
                    Image(systemName: "video.slash.fill")
                        .font(.system(size: 7.5, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 18, height: 18)
                        .background(
                            Color.black.opacity(0.60),
                            in: Circle()
                        )
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    Color.white.opacity(0.14),
                                    lineWidth: 0.45
                                )
                        }
                        .offset(
                            x: -bubbleSide * 0.31,
                            y: bubbleSide * 0.31
                        )
                }
            }
            .frame(
                width: bubbleSide + 24,
                height: bubbleSide + 12
            )
            .scaleEffect(breath)
            .offset(x: floatX, y: floatY)
            .animation(
                reduceMotion
                    ? nil
                    : .easeOut(duration: 0.16),
                value: level
            )

            Text(member.name.isEmpty ? Tr("成员") : member.name)
                .font(pfExact(11, speaking ? .semibold : .medium))
                .foregroundColor(
                    .white.opacity(speaking ? 1 : 0.78)
                )
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                .padding(.horizontal, 9)
                .frame(height: 24)
                .background {
                    NativeMediaGlassSurface(
                        shape: AnyShape(
                            Capsule(style: .continuous)
                        ),
                        interactive: false,
                        showsEdge: true,
                        clear: false,
                        tint: speaking
                            ? groupRoomAccent.opacity(0.14)
                            : Color(hex: 0x171A20).opacity(0.48),
                        veilStrength: 0.22
                    )
                }
        }
        .frame(maxWidth: .infinity)
        .frame(height: compact ? 98 : 108)
        .offset(y: floatY * 0.30)
    }

    private func groupEmptySeat(
        index: Int,
        compact: Bool,
        floatX: CGFloat,
        floatY: CGFloat
    ) -> some View {
        let canInvite = call.phase == .active && !call.groupCallFull
        return Button {
            guard canInvite else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            showInvite = true
        } label: {
            let bubbleSide: CGFloat = compact ? 64 : 72
            VStack(spacing: compact ? 4 : 6) {
                ZStack {
                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: canInvite,
                        showsEdge: true,
                        clear: !canInvite,
                        tint: Color(hex: 0x171C24).opacity(
                            canInvite ? 0.42 : 0.22
                        ),
                        veilStrength: 0.20
                    )
                    .frame(width: bubbleSide, height: bubbleSide)

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(
                                        canInvite ? 0.18 : 0.08
                                    ),
                                    .clear
                                ],
                                center: .topLeading,
                                startRadius: 1,
                                endRadius: bubbleSide * 0.72
                            )
                        )
                        .frame(width: bubbleSide, height: bubbleSide)

                    Circle()
                        .stroke(
                            Color.white.opacity(canInvite ? 0.22 : 0.10),
                            style: StrokeStyle(
                                lineWidth: 1,
                                dash: [4, 3]
                            )
                        )
                        .frame(
                            width: bubbleSide - 12,
                            height: bubbleSide - 12
                        )
                    Image(systemName: canInvite
                          ? "person.badge.plus"
                          : "plus")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white.opacity(canInvite ? 0.56 : 0.26))
                }
                .frame(
                    width: bubbleSide + 24,
                    height: bubbleSide + 12
                )
                .offset(x: floatX, y: floatY)

                Text(Tr("空麦位"))
                    .font(pfExact(11, .medium))
                    .foregroundColor(
                        .white.opacity(canInvite ? 0.50 : 0.28)
                    )
                    .lineLimit(1)
                    .padding(.horizontal, 9)
                    .frame(height: 24)
                    .background {
                        NativeMediaGlassSurface(
                            shape: AnyShape(
                                Capsule(style: .continuous)
                            ),
                            interactive: false,
                            showsEdge: true,
                            clear: true
                        )
                    }
            }
            .frame(maxWidth: .infinity)
            .frame(height: compact ? 98 : 108)
            .offset(y: floatY * 0.30)
        }
        .buttonStyle(.plain)
        .disabled(!canInvite)
        .accessibilityLabel(
            canInvite
                ? Tr("邀请成员加入空麦位") + " \(index + 1)"
                : Tr("空麦位") + " \(index + 1)"
        )
    }

    private func speakOn(_ m: GroupCallMember) -> Bool {
        guard !m.muted else { return false }
        let lv = call.speakerLevels[m.userId] ?? 0
        guard lv > 0.10 else { return false }
        let top = call.speakerLevels.values.max() ?? 0
        return lv >= top
    }

    private var callModeText: String {
        if call.isGroupCall {
            return call.isVideo ? Tr("群视频通话") : Tr("群语音通话")
        }
        return call.isVideo ? Tr("视频通话") : Tr("语音通话")
    }

    private var statusText: String {
        if call.isGroupCall {
            switch call.phase {
            case .incoming:   return "邀请你加入群语音通话…"
            case .outgoing:   return "正在邀请群成员…"
            case .connecting: return "正在接通…"
            case .active:     return timeText
            case .idle:       return ""
            }
        }
        switch call.phase {
        case .incoming:   return call.isVideo ? "邀请你视频通话…" : "邀请你语音通话…"
        case .outgoing:   return "正在等待对方接受邀请…"
        case .connecting: return "正在接通…"
        case .active:     return timeText
        case .idle:       return ""
        }
    }

    private var hintText: String {
        let t = call.tip
        if call.phase == .idle { return "" }
        if t == "未接听" || t == "对方已拒绝" || t == "对方不在线" { return t + "，建议稍后尝试" }
        if t.contains("失败") || t.contains("断开") { return t }

        if call.weakNet { return "网络不太稳定，正在重连…" }

        if call.peerCameraOff { return "对方已关闭摄像头" }
        if call.peerMuted { return "对方已静音" }
        return ""
    }

    private var timeText: String {
        String(format: "%02d:%02d", call.seconds / 60, call.seconds % 60)
    }

    private var bottomBar: some View {
        Group {
            if call.phase == .incoming {
                VStack(spacing: 18) {
                    HStack(spacing: 62) {
                        roundKey(
                            label: "拒绝",
                            role: .destructive,
                            action: { call.reject() }
                        )
                        roundKey(
                            label: "接听",
                            role: .accept,
                            action: {
                                if call.isGroupCall {
                                    call.acceptGroupCall()
                                } else {
                                    call.accept()
                                }
                            }
                        ) {
                            Image(systemName: call.isVideo ? "video.fill" : "phone.fill")
                                .font(.system(size: 27, weight: .medium))
                        }
                    }

                    HStack(spacing: 10) {
                        if call.isVideo && !call.isGroupCall {
                            callSecondaryPill(
                                title: Tr("仅语音接听"),
                                symbol: "mic.fill",
                                active: false
                            ) {
                                call.accept(asAudio: true)
                            }
                        }
                        callSecondaryPill(
                            title: Tr("拒绝并回复"),
                            symbol: "text.bubble.fill",
                            active: false
                        ) {
                            showReplies = true
                        }
                    }
                }
                .padding(.bottom, 42)
            } else if call.isGroupCall && call.phase == .active {
                groupRoomControls
            } else if call.isVideo {
                VStack(spacing: 14) {
                    if call.phase == .active {
                        HStack(spacing: 10) {
                            callSecondaryPill(
                                title: call.blurBackground ? Tr("关闭背景模糊") : Tr("模糊背景"),
                                symbol: "person.crop.rectangle",
                                active: call.blurBackground
                            ) {
                                call.toggleBlurBackground()
                            }
                            callSecondaryPill(
                                title: Tr("切换为语音"),
                                symbol: "phone.fill",
                                active: false
                            ) {
                                call.switchVideo()
                            }
                        }
                    }

                    HStack(spacing: 2) {
                        dockMicKey
                        dockSpeakerKey
                        dockHangupKey
                        dockCameraKey
                        dockFlipKey
                    }
                    .padding(.horizontal, 10)
                }
                .padding(.top, 18)
                .padding(.bottom, 26)
                .background(callBottomFalloff)
            } else {
                if call.phase == .active {
                    VStack(spacing: 16) {
                        if !call.isGroupCall {
                            callSecondaryPill(
                                title: Tr("切换为视频通话"),
                                symbol: "video.fill",
                                active: false
                            ) {
                                call.switchVideo()
                            }
                        }

                        HStack(spacing: 8) {
                            dockMicKey
                            dockSpeakerKey
                            dockHangupKey
                        }
                        .padding(.horizontal, 28)
                    }
                    .padding(.top, 20)
                    .padding(.bottom, 42)
                    .frame(maxWidth: .infinity)
                    .background(callBottomFalloff)
                } else {
                    HStack(spacing: 34) {
                        micKey
                        hangupKey
                    }
                    .padding(.bottom, 42)
                }
            }
        }
    }

    private var groupRoomControls: some View {
        HStack(spacing: 6) {
            dockMicKey
            dockSpeakerKey
            dockInviteKey
            if call.isVideo {
                dockCameraKey
            }
            dockHangupKey
        }
        .padding(.horizontal, 8)
        .frame(height: 84)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(
                    RoundedRectangle(
                        cornerRadius: 36,
                        style: .continuous
                    )
                ),
                interactive: true,
                showsEdge: true,
                clear: false,
                tint: Color(hex: 0x12161C).opacity(0.52),
                veilStrength: 0.26
            )
        }
        .shadow(color: .black.opacity(0.22), radius: 16, y: 8)
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 20)
        .frame(maxWidth: .infinity)
        .background(callBottomFalloff)
    }

    private var dockInviteKey: some View {
        dockKey(
            label: Tr("邀请"),
            role: .glass,
            accessibilityLabel: Tr("邀请成员加入房间")
        ) {
            showInvite = true
        } icon: {
            Image(systemName: "person.badge.plus")
                .font(.system(size: 22, weight: .medium))
        }
    }

    private var callBottomFalloff: some View {
        LinearGradient(
            colors: [
                Color.clear,
                Color.black.opacity(0.14),
                Color.black.opacity(0.38)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea(edges: .bottom)
        .allowsHitTesting(false)
    }

    private func callSecondaryPill(title: String, symbol: String,
                                   active: Bool,
                                   action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 11.5, weight: .semibold))
                Text(title)
                    .font(pf(12.5, .medium))
                    .lineLimit(1)
            }
            .foregroundColor(
                (active ? CallControlRole.active : CallControlRole.glass).ink
            )
            .padding(.horizontal, 13)
            .frame(height: 34)
            .background {
                CallControlCapsuleBackground(
                    role: active ? .active : .glass
                )
            }
        }
        .buttonStyle(CallControlPressStyle(scale: 0.95))
    }

    private var micKey: some View {
        roundKey(key: call.muted ? "ui.callMicOff" : "ui.callMic",
                 symbol: call.muted ? "mic.slash.fill" : "mic.fill",
                 builtin: call.muted ? I.callMicOff : I.callMic,
                 label: call.muted ? "麦克风已关" : "麦克风已开",
                 role: call.muted ? .active : .glass) { call.toggleMute() }
    }

    private var dockMicKey: some View {
        dockKey(
            key: call.muted ? "ui.callMicOff" : "ui.callMic",
            symbol: call.muted ? "mic.slash.fill" : "mic.fill",
            builtin: call.muted ? I.callMicOff : I.callMic,
            label: call.muted ? Tr("取消静音") : Tr("静音"),
            engaged: call.muted
        ) {
            call.toggleMute()
        }
    }

    private var dockSpeakerKey: some View {
        dockKey(
            key: call.speakerOn ? "ui.callSpeaker" : "ui.callSpeakerOff",
            symbol: call.speakerOn ? "speaker.wave.2.fill" : "speaker.fill",
            builtin: call.speakerOn ? I.callSpeaker : I.callSpeakerOff,
            label: call.speakerOn ? Tr("扬声器") : Tr("听筒"),
            engaged: call.speakerOn
        ) {
            call.toggleSpeaker()
        }
        .onLongPressGesture(minimumDuration: 0.35) {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            audioDevices = call.audioDevices()
            showAudioDevices = true
        }
    }

    private var dockHangupKey: some View {
        dockKey(
            label: call.phase == .active ? Tr("挂断") : Tr("取消"),
            role: .destructive,
            accessibilityLabel: call.phase == .active ? Tr("挂断通话") : Tr("取消通话"),
            primary: true
        ) {
            call.hangup()
        } icon: {
            CallIcon(
                key: "ui.callHangup",
                symbol: "phone.down.fill",
                builtin: I.callHangup,
                size: 28
            )
        }
    }

    private var dockCameraKey: some View {
        dockKey(
            label: call.cameraOff ? Tr("打开视频") : Tr("关闭视频"),
            role: call.cameraOff ? .active : .glass,
            accessibilityLabel: call.cameraOff ? Tr("打开摄像头") : Tr("关闭摄像头"),
            engaged: call.cameraOff
        ) {
            call.toggleCamera()
        } icon: {
            Image(systemName: call.cameraOff ? "video.slash.fill" : "video.fill")
                .font(.system(size: 22, weight: .medium))
        }
    }

    private var dockFlipKey: some View {
        dockKey(
            label: Tr("翻转"),
            role: .glass,
            accessibilityLabel: Tr("翻转摄像头")
        ) {
            call.flipCamera()
        } icon: {
            Image(systemName: "arrow.triangle.2.circlepath.camera")
                .font(.system(size: 22, weight: .medium))
        }
    }

    private func dockKey(
        key: String = "",
        symbol: String,
        builtin: String? = nil,
        label: String,
        engaged: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let role: CallControlRole = engaged ? .active : .glass
        return dockKey(
            label: label,
            role: role,
            accessibilityLabel: label,
            engaged: engaged,
            action: action
        ) {
            CallIcon(
                key: key,
                symbol: symbol,
                builtin: builtin,
                size: 24,
                color: role.ink
            )
        }
    }

    private func dockKey<Icon: View>(
        label: String,
        role: CallControlRole,
        accessibilityLabel: String,
        engaged: Bool = false,
        primary: Bool = false,
        action: @escaping () -> Void,
        @ViewBuilder icon: () -> Icon
    ) -> some View {
        VStack(spacing: 7) {
            Button(action: action) {
                icon()
                    .foregroundColor(role.ink)
                    .frame(width: 56, height: 56)
                    .background {
                        CallControlCircleBackground(
                            role: role,
                            size: 56
                        )
                    }
            }
            .buttonStyle(CallControlPressStyle())
            .accessibilityLabel(Text(accessibilityLabel))

            Text(label)
                .font(pfExact(11.5, primary ? .semibold : .medium))
                .foregroundColor(role.labelInk)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .frame(maxWidth: .infinity)
    }

    private var micBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "mic.slash.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
            Text(Tr("麦克风没开，对方听不到你"))
                .font(pfExact(13.5))
                .foregroundColor(.white)
                .lineLimit(2)
            Spacer(minLength: 6)
            Button { call.retryMic() } label: {
                Text(Tr("重试"))
                    .font(pfExact(13.5, .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .overlay(Capsule().stroke(Color.white.opacity(0.75), lineWidth: 1))
            }
            .buttonStyle(CallControlPressStyle(scale: 0.94))
            Button { call.openMicSettings() } label: {
                Text(Tr("去开启"))
                    .font(pfExact(13.5, .semibold))
                    .foregroundColor(.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white))
            }
            .buttonStyle(CallControlPressStyle(scale: 0.94))
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color(hex: 0xE08A10).opacity(0.95)))
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private var speakerKey: some View {
        roundKey(key: call.speakerOn ? "ui.callSpeaker" : "ui.callSpeakerOff",
                 symbol: call.speakerOn ? "speaker.wave.2.fill" : "speaker.slash.fill",
                 builtin: call.speakerOn ? I.callSpeaker : I.callSpeakerOff,
                 label: call.speakerOn ? "扬声器已开" : "扬声器已关",
                 role: call.speakerOn ? .active : .glass) { call.toggleSpeaker() }

            .onLongPressGesture(minimumDuration: 0.35) {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                audioDevices = call.audioDevices()
                showAudioDevices = true
            }
    }

    private var hangupKey: some View {
        roundKey(label: call.phase == .active ? "挂断" : "取消",
                 role: .destructive) { call.hangup() }
    }

    private var flipKey: some View {
        roundKey(label: "翻转",
                 role: .glass,
                 action: { call.flipCamera() }) {
            Image(systemName: "arrow.triangle.2.circlepath.camera")
                .font(.system(size: 26, weight: .medium))
        }
    }

    private var cameraKey: some View {
        roundKey(label: call.cameraOff ? "摄像头已关" : "摄像头已开",
                 role: call.cameraOff ? .active : .glass,
                 action: { call.toggleCamera() }) {
            Image(systemName: call.cameraOff ? "video.slash.fill" : "video.fill")
                .font(.system(size: 26, weight: .medium))
        }
    }

    private func roundKey(key: String, symbol: String, builtin: String,
                          label: String, role: CallControlRole,
                          action: @escaping () -> Void) -> some View {
        return
        roundKey(label: label,
                 role: role,
                 action: action) {
            CallIcon(
                key: key,
                symbol: symbol,
                builtin: builtin,
                size: 30,
                color: role.ink
            )
        }
    }

    private func roundKey(label: String, role: CallControlRole,
                          action: @escaping () -> Void) -> some View {
        roundKey(label: label, role: role, action: action) {
            CallIcon(
                key: "ui.callHangup",
                symbol: "phone.down.fill",
                builtin: I.callHangup,
                size: 72,
                color: role.ink
            )
        }
    }

    private func roundKey<Icon: View>(label: String, role: CallControlRole,
                                      action: @escaping () -> Void,
                                      @ViewBuilder icon: () -> Icon) -> some View {
        VStack(spacing: 12) {
            Button(action: action) {
                icon()
                    .foregroundColor(role.ink)
                    .frame(width: 72, height: 72)
                    .background {
                        CallControlCircleBackground(
                            role: role,
                            size: 72
                        )
                    }
            }
            .buttonStyle(CallControlPressStyle(scale: 0.91))
            Text(label)
                .font(pfExact(13, .medium))
                .foregroundColor(role.labelInk)
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                call.minimize()
            } label: {
                CallIcon(key: "ui.callMinimize", symbol: "rectangle.inset.bottomright.filled",
                         builtin: I.callMinimize, size: 20)
                    .frame(width: 42, height: 42)
                    .background {
                        CallControlCircleBackground(
                            role: .glass,
                            size: 42,
                            elevated: false
                        )
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(CallControlPressStyle(scale: 0.94))
            .padding(.leading, 16)

            Spacer()

            Button {
                showInvite = true
            } label: {
                CallIcon(key: "ui.callAdd", symbol: "plus", builtin: I.callAdd, size: 17)
                    .frame(width: 42, height: 42)
                    .background {
                        CallControlCircleBackground(
                            role: .glass,
                            size: 42,
                            elevated: false
                        )
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(CallControlPressStyle(scale: 0.94))
            .padding(.trailing, 16)
        }
        .overlay {
            HStack(spacing: 6) {
                Image(
                    systemName: call.isGroupCall
                        ? (call.isVideo ? "video.fill" : "waveform")
                        : (call.isVideo ? "video.fill" : "phone.fill")
                )
                    .font(.system(size: 11.5, weight: .semibold))
                Text(call.isGroupCall ? groupRoomKindText : callModeText)
                    .font(pfExact(12.5, .medium))
                    .lineLimit(1)
            }
            .foregroundColor(.white.opacity(0.82))
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(Capsule().fill(Color.black.opacity(0.24)))
            .overlay(Capsule().stroke(Color.white.opacity(0.09), lineWidth: 0.5))
        }
        .padding(.top, 17)
    }

    private var miniBarOld: some View {
        HStack(spacing: 8) {
            Circle().fill(C.green).frame(width: 8, height: 8)
            Text(call.phase == .active ? "通话中 \(timeText)" : call.tip)
                .font(pfExact(14))
                .foregroundColor(.white)
            Spacer(minLength: 0)
            Button {
                call.restore()
            } label: {
                Text(Tr("回到通话")).font(pfExact(14)).foregroundColor(Color(hex: 0x19A47A))
            }
            .buttonStyle(.plain)
            Button {
                call.hangup()
            } label: {
                CallIcon(key: "ui.callHangup", symbol: "phone.down.fill", builtin: I.callHangup, size: 24)
            }
            .buttonStyle(.plain)
            .padding(.leading, 8)
        }
        .padding(.horizontal, 14)
        .frame(height: 42)
        .background(Capsule().fill(Color.black.opacity(0.72)))
        .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 0.5))
        .padding(.horizontal, 12)
        .padding(.top, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    @State private var groupMembers: [User] = []

    private var inviteList: [User] {
        if call.isGroupCall && !call.groupChatId.isEmpty {
            let mine = app.me?.id ?? ""
            return groupMembers.filter { u in
                u.id != mine && !call.roster.contains(where: { $0.userId == u.id })
            }
        }
        return app.contacts
    }

    private var inviteSheet: some View {
        VStack(spacing: 0) {
            HStack {
                Text(Tr("添加通话"))
                    .font(.headline)
                Spacer()
                Button(Tr("完成")) {
                    showInvite = false
                }
                .fontWeight(.semibold)
            }
            .padding(.horizontal, 18)
            .frame(height: 52)

            Divider()

            List {
                Section {
                    if inviteList.isEmpty {
                        Text(call.isGroupCall
                             ? Tr("这个群里没有可以再拉的人了（要么已经在通话里，要么只有你自己）。想拉别人先把人加进群。")
                             : Tr("还没有好友可以邀请"))
                            .font(pf(13.5)).foregroundColor(C.subLabel)
                    }
                    ForEach(inviteList) { u in
                        Button {
                            showInvite = false
                            let name = u.nickname ?? u.username ?? "好友"
                            Task {

                                if call.isGroupCall {
                                    call.inviteToCall(u.id)
                                    app.show(Tr("已邀请 ") + name + Tr(" 加入通话"))
                                } else {
                                    let msg = await call.invite(userId: u.id, name: name)
                                    app.show(msg)
                                }
                            }
                        } label: {
                            HStack(spacing: 10) {
                                Avatar(path: u.avatar ?? "", size: 36, radius: 6)
                                Text(u.nickname ?? u.username ?? Tr("好友"))
                                    .nicknameStyle(.contact)
                                    .foregroundColor(C.label)
                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text(call.groupCallFull
                         ? Tr("通话人数已满（最多 9 人）")
                         : Tr("邀请好友加入通话") + "（" + String(call.roster.count) + "/9）")
                } footer: {
                    Text(call.isGroupCall
                         ? Tr("群通话只能邀请**本群成员**（对方会看到群通话来电，接听即入会）。不是群成员的，先拉进群再来邀请。")
                         : Tr("对方会收到一条邀请消息，点那条消息就能回拨给你。"))
                }
            }
            .listStyle(.insetGrouped)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)

        .task {
            guard call.isGroupCall, !call.groupChatId.isEmpty, groupMembers.isEmpty else { return }
            if let r = try? await API.shared.chatMembers(chatId: call.groupChatId) {
                groupMembers = r.members
            }
        }
    }
}

private struct GroupVoiceRoomBackdrop: View {
    let accent: Color
    let level: CGFloat
    let reduceMotion: Bool

    var body: some View {
        GeometryReader { geo in
            TimelineView(
                .animation(
                    minimumInterval: 1.0 / 12.0,
                    paused: reduceMotion
                )
            ) { timeline in
                let time = timeline.date
                    .timeIntervalSinceReferenceDate
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(hex: 0x0A0F16).opacity(0.12),
                            Color(hex: 0x0D131D).opacity(0.30),
                            Color(hex: 0x06080D).opacity(0.52)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    accent.opacity(
                                        0.24 + level * 0.10
                                    ),
                                    accent.opacity(0.08),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 4,
                                endRadius: geo.size.width * 0.56
                            )
                        )
                        .frame(
                            width: geo.size.width * 0.94,
                            height: geo.size.width * 0.94
                        )
                        .position(
                            x: geo.size.width * 0.28
                                + (reduceMotion ? 0 : CGFloat(
                                    sin(time * 0.24)
                                ) * 18),
                            y: geo.size.height * 0.20
                                + (reduceMotion ? 0 : CGFloat(
                                    cos(time * 0.20)
                                ) * 14)
                        )

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(hex: 0x7267FF)
                                        .opacity(0.20),
                                    Color(hex: 0x2C8FFF)
                                        .opacity(0.07),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 3,
                                endRadius: geo.size.width * 0.54
                            )
                        )
                        .frame(
                            width: geo.size.width * 0.86,
                            height: geo.size.width * 0.86
                        )
                        .position(
                            x: geo.size.width * 0.82
                                + (reduceMotion ? 0 : CGFloat(
                                    cos(time * 0.19)
                                ) * 20),
                            y: geo.size.height * 0.74
                                + (reduceMotion ? 0 : CGFloat(
                                    sin(time * 0.22)
                                ) * 16)
                        )

                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(0.055),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 1,
                                endRadius: geo.size.width * 0.34
                            )
                        )
                        .frame(
                            width: geo.size.width * 0.72,
                            height: geo.size.width * 0.72
                        )
                        .position(
                            x: geo.size.width * 0.52,
                            y: geo.size.height * 0.48
                        )
                }
                .frame(
                    width: geo.size.width,
                    height: geo.size.height
                )
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

private struct GroupVoiceLiveBars: View {
    let accent: Color
    let level: CGFloat
    let reduceMotion: Bool

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 20.0,
                paused: reduceMotion
            )
        ) { timeline in
            let time = timeline.date
                .timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 2.4) {
                ForEach(0..<4, id: \.self) { index in
                    let wave = reduceMotion
                        ? CGFloat(0.56)
                        : CGFloat(
                            (
                                sin(
                                    time * 6.0
                                        + Double(index) * 1.18
                                ) + 1
                            ) / 2
                        )
                    Capsule(style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    accent,
                                    accent.opacity(0.62)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(
                            width: 3.1,
                            height: 4 + wave * (8 + level * 8)
                        )
                }
            }
        }
        .accessibilityHidden(true)
    }
}

private struct GroupVoiceBubbleSurface: View {
    let accent: Color
    let speaking: Bool
    let level: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            ZStack {
                NativeMediaGlassSurface(
                    shape: AnyShape(Circle()),
                    interactive: false,
                    showsEdge: true,
                    clear: false,
                    tint: accent.opacity(
                        speaking ? 0.18 : 0.085
                    ),
                    veilStrength: speaking ? 0.14 : 0.18
                )

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(
                                    speaking ? 0.32 : 0.21
                                ),
                                Color.white.opacity(0.055),
                                Color.clear
                            ],
                            center: UnitPoint(x: 0.28, y: 0.20),
                            startRadius: 0,
                            endRadius: side * 0.74
                        )
                    )

                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.52),
                                Color.white.opacity(0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(
                        width: side * 0.42,
                        height: side * 0.18
                    )
                    .rotationEffect(.degrees(-27))
                    .offset(
                        x: -side * 0.18,
                        y: -side * 0.25
                    )

                Circle()
                    .stroke(
                        speaking
                            ? accent.opacity(
                                0.62 + min(0.30, level * 0.38)
                            )
                            : Color.white.opacity(0.24),
                        lineWidth: speaking ? 1.25 : 0.8
                    )

                Circle()
                    .stroke(
                        Color.white.opacity(0.11),
                        lineWidth: 0.55
                    )
                    .padding(side * 0.055)
            }
        }
        .shadow(
            color: speaking
                ? accent.opacity(0.34 + level * 0.18)
                : Color.black.opacity(0.18),
            radius: speaking ? 16 : 10,
            y: speaking ? 6 : 4
        )
    }
}

struct CallMiniWindow: View {
    @ObservedObject private var call = CallCenter.shared
    @State private var islandOrigin: CGPoint? = nil
    @State private var dragDelta: CGSize = .zero
    @State private var islandExpanded = false

    var body: some View {
        GeometryReader { geo in
            let fullWidth = min(
                call.isVideo ? 332 : 288,
                max(232, geo.size.width - 28)
            )
            let compactWidth = min(
                call.isVideo ? 194 : 170,
                fullWidth
            )
            let fullHeight: CGFloat = call.isVideo ? 72 : 56
            let compactHeight: CGFloat = 42
            let w = islandExpanded ? fullWidth : compactWidth
            let h = islandExpanded ? fullHeight : compactHeight
            let topSafe = max(geo.safeAreaInsets.top, 24)
            let minX: CGFloat = 8
            let minY = max(8, topSafe - 12)
            let maxX = max(minX, geo.size.width - w - 8)
            let maxY = max(
                minY,
                geo.size.height - h - L.tabH - L.safeBottom - 8
            )
            let defaultOrigin = CGPoint(
                x: min(max(minX, (geo.size.width - w) / 2), maxX),
                y: minY
            )
            let base = islandOrigin ?? defaultOrigin
            let x = min(max(base.x + dragDelta.width, minX), maxX)
            let y = min(max(base.y + dragDelta.height, minY), maxY)
            islandBody(width: w, height: h)
                .position(
                    x: x + w / 2,
                    y: y + h / 2
                )
                .scaleEffect(dragDelta == .zero ? 1 : 0.975)
                .highPriorityGesture(
                    DragGesture(minimumDistance: 10)
                        .onChanged { value in
                            dragDelta = value.translation
                        }
                        .onEnded { value in
                            let moved = abs(value.translation.width) > 24
                                || abs(value.translation.height) > 24
                            let nextX: CGFloat
                            if moved {
                                nextX = (base.x + value.translation.width)
                                    + w / 2 < geo.size.width / 2
                                    ? minX
                                    : maxX
                            } else {
                                nextX = defaultOrigin.x
                            }
                            let nextY = min(
                                max(
                                    base.y + value.translation.height,
                                    minY
                                ),
                                maxY
                            )
                            withAnimation(
                                .spring(
                                    response: 0.32,
                                    dampingFraction: 0.84
                                )
                            ) {
                                islandOrigin = CGPoint(x: nextX, y: nextY)
                                dragDelta = .zero
                            }
                            UISelectionFeedbackGenerator()
                                .selectionChanged()
                        }
                )
                .accessibilityHint(Tr("拖动调整画中画位置"))
        }
    }

    @ViewBuilder
    private func islandBody(width: CGFloat, height: CGFloat) -> some View {
        if islandExpanded {
            expandedIslandBody(width: width, height: height)
                .transition(.opacity)
        } else {
            compactIslandBody(width: width, height: height)
                .transition(.opacity)
        }
    }

    private func compactIslandBody(
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(
                .interactiveSpring(
                    response: 0.34,
                    dampingFraction: 0.80,
                    blendDuration: 0.03
                )
            ) {
                islandExpanded = true
            }
        } label: {
            HStack(spacing: 7) {
                islandArtwork(size: call.isVideo ? 30 : 28)

                if call.phase == .active {
                    if call.isVideo {
                        Image(systemName: call.cameraOff
                              ? "video.slash.fill"
                              : "video.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(
                                call.cameraOff
                                    ? Color.white.opacity(0.54)
                                    : Color(hex: 0x30D158)
                            )
                    } else {
                        MiniCallWaveform()
                            .frame(width: 17, height: 16)
                    }
                    Text(miniTimeText)
                        .font(pfExact(12.5, .semibold))
                        .foregroundColor(.white.opacity(0.92))
                        .monospacedDigit()
                        .lineLimit(1)
                } else {
                    Image(systemName: call.isVideo
                          ? "video.fill" : "phone.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color(hex: 0x30D158))
                    Text(call.phase == .incoming
                         ? Tr("来电") : Tr("呼叫中"))
                        .font(pfExact(11.5, .semibold))
                        .foregroundColor(.white.opacity(0.86))
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .frame(width: width, height: height)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .background(
            Color.black,
            in: Capsule(style: .continuous)
        )
        .overlay {
            Capsule(style: .continuous)
                .strokeBorder(
                    Color.white.opacity(0.070),
                    lineWidth: 0.6
                )
        }
        .shadow(color: .black.opacity(0.34), radius: 18, y: 9)
        .accessibilityLabel(Tr("展开灵动岛通话控制"))
    }

    private func expandedIslandBody(
        width: CGFloat,
        height: CGFloat
    ) -> some View {
        HStack(spacing: 9) {
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                call.restore()
            } label: {
                HStack(spacing: 9) {
                    islandArtwork(size: call.isVideo ? 50 : 38)

                    VStack(alignment: .leading, spacing: 1.5) {
                        Text(call.peerName.isEmpty ? Tr("通话") : call.peerName)
                            .font(pfExact(13.5, .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Text(islandStatusText)
                            .font(pfExact(10.5, .medium))
                            .foregroundColor(.white.opacity(0.64))
                            .monospacedDigit()
                            .lineLimit(1)
                    }

                    Spacer(minLength: 2)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("回到通话"))

            if call.phase == .active && !call.isVideo {
                MiniCallWaveform()
                    .frame(width: 18, height: 18)
            }

            islandControl(
                symbol: call.muted ? "mic.slash.fill" : "mic.fill",
                label: call.muted ? Tr("取消静音") : Tr("静音"),
                fill: call.muted
                    ? Color(hex: 0xFF9F0A)
                    : Color.white.opacity(0.12),
                ink: .white
            ) {
                UISelectionFeedbackGenerator().selectionChanged()
                call.toggleMute()
            }

            islandControl(
                symbol: "phone.down.fill",
                label: Tr("挂断通话"),
                fill: Color(hex: 0xFA5151),
                ink: .white
            ) {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                call.hangup()
            }
        }
        .padding(.horizontal, 8)
        .frame(width: width, height: height)
        .background(
            Color.black,
            in: RoundedRectangle(cornerRadius: height / 2, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                .strokeBorder(Color.white.opacity(0.065), lineWidth: 0.6)
        }
        .shadow(color: .black.opacity(0.34), radius: 18, y: 9)
    }

    @ViewBuilder
    private func islandArtwork(size: CGFloat) -> some View {
        if call.isVideo {
            ZStack {
                VideoSurface(track: call.remoteVideo ?? call.localVideo)
                if call.remoteVideo == nil && call.localVideo == nil {
                    Avatar(
                        path: call.peerAvatar,
                        size: size * 0.70,
                        radius: size * 0.35,
                        circle: true
                    )
                }
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.34)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Image(systemName: call.isGroupCall
                      ? "video.fill"
                      : "phone.fill")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 17, height: 17)
                    .background(
                        Color(hex: 0x30D158),
                        in: Circle()
                    )
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: .bottomLeading
                    )
                    .padding(4)
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.13), lineWidth: 0.6)
            }
        } else {
            Avatar(
                path: call.peerAvatar,
                size: size,
                radius: size / 2,
                circle: true
            )
            .overlay {
                Circle()
                    .strokeBorder(Color.white.opacity(0.13), lineWidth: 0.6)
            }
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: call.isGroupCall ? "waveform" : "phone.fill")
                    .font(.system(size: 7.5, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 16, height: 16)
                    .background(Color(hex: 0x30D158), in: Circle())
                    .overlay {
                        Circle()
                            .stroke(Color.black, lineWidth: 2)
                    }
                    .offset(x: 2, y: 2)
            }
        }
    }

    private func islandControl(
        symbol: String,
        label: String,
        fill: Color,
        ink: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(ink)
                .frame(width: 32, height: 32)
                .background(fill, in: Circle())
                .frame(width: 40, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var islandStatusText: String {
        if call.phase == .active { return miniTimeText }
        if !call.tip.isEmpty { return call.tip }
        if call.isGroupCall {
            return call.isVideo ? Tr("视频房") : Tr("语音房")
        }
        return call.isVideo ? Tr("视频通话") : Tr("语音通话")
    }

    private var miniTimeText: String {
        let s = call.seconds
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, sec)
            : String(format: "%02d:%02d", m, sec)
    }
}

private struct MiniCallWaveform: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 12.0,
                paused: reduceMotion || !surfaceMotionActive
            )
        ) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 1.8) {
                ForEach(0..<4, id: \.self) { index in
                    let wave = CGFloat(
                        (sin(time * 5.2 + Double(index) * 1.15) + 1) / 2
                    )
                    Capsule()
                        .fill(Color(hex: 0x30D158))
                        .frame(width: 2.1, height: 4 + wave * 10)
                }
            }
        }
    }
}

struct HangUpIcon: View {
    var width: CGFloat = 66
    var body: some View {
        let h = width * 0.25
        let s = width / 66
        return Path { p in
            p.move(to: CGPoint(x: 3 * s, y: 5.4 * s))
            p.addQuadCurve(to: CGPoint(x: 63 * s, y: 5.4 * s),
                           control: CGPoint(x: 33 * s, y: 0.4 * s))
            p.addLine(to: CGPoint(x: 63 * s, y: 9.2 * s))
            p.addQuadCurve(to: CGPoint(x: 43 * s, y: 13.2 * s),
                           control: CGPoint(x: 53 * s, y: 13.4 * s))
            p.addLine(to: CGPoint(x: 23 * s, y: 13.2 * s))
            p.addQuadCurve(to: CGPoint(x: 3 * s, y: 9.2 * s),
                           control: CGPoint(x: 13 * s, y: 13.4 * s))
            p.closeSubpath()
        }
        .fill(Color.white)
        .frame(width: width, height: max(8, h))
    }
}

struct PipIcon: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let line = max(1.4, w * 0.09)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: w * 0.16, style: .continuous)
                    .stroke(Color.white, lineWidth: line)
                    .frame(width: w * 0.86, height: h * 0.86)
                RoundedRectangle(cornerRadius: w * 0.12, style: .continuous)
                    .fill(Color.black.opacity(0.35))
                    .overlay(RoundedRectangle(cornerRadius: w * 0.12, style: .continuous)
                        .stroke(Color.white, lineWidth: line))
                    .frame(width: w * 0.52, height: h * 0.40)
                    .offset(x: w * 0.48, y: h * 0.60)
            }
        }
    }
}

struct PlusIcon: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            Path { p in
                p.move(to: CGPoint(x: 0, y: w / 2))
                p.addLine(to: CGPoint(x: w, y: w / 2))
                p.move(to: CGPoint(x: w / 2, y: 0))
                p.addLine(to: CGPoint(x: w / 2, y: w))
            }
            .stroke(Color.white, style: StrokeStyle(lineWidth: max(1.6, w * 0.11), lineCap: .round))
        }
    }
}

struct CallIcon: View {
    let key: String
    var symbol: String = "circle"
    var builtin: String? = nil
    var size: CGFloat = 24
    var color: Color = .white

    var body: some View {
        if let v = IconOverrides.custom(key), !v.isEmpty {
            if v.hasPrefix("<svg") {
                SVGIcon(markup: v, size: size, color: color)
            } else if v.hasPrefix("http") || v.hasPrefix("/uploads") || v.hasPrefix("data:") {
                RemoteImage(path: v).frame(width: size, height: size)
            } else {
                Text(v)
                    .font(pfStyled(size: size * 0.9))
                    .foregroundColor(color)
                    .frame(width: size, height: size)
            }
        } else if let b = builtin {
            SVGIcon(markup: b, size: size, color: color)
        } else {
            Image(systemName: symbol)
                .font(.system(size: size * 0.9, weight: .medium))
                .foregroundColor(color)
                .frame(width: size, height: size)
        }
    }
}

struct MarqueeText: View {
    let text: String
    var size: CGFloat = 15
    var duration: Double = 7
    @State private var x: CGFloat = 0
    @State private var ready = false

    var body: some View {
        GeometryReader { geo in
            Text(text)
                .font(pfExact(size))
                .foregroundColor(.white.opacity(0.72))
                .fixedSize()
                .offset(x: x)
                .onAppear {
                    guard !ready else { return }
                    ready = true
                    x = geo.size.width
                    withAnimation(.linear(duration: duration).repeatForever(autoreverses: false)) {
                        x = -geo.size.width
                    }
                }
        }
        .frame(height: size + 6)
    }
}

struct VideoSurface: UIViewRepresentable {
    let track: RTCVideoTrack?

    final class Holder {
        var attached: RTCVideoTrack?
    }

    func makeCoordinator() -> Holder { Holder() }

    func makeUIView(context: Context) -> RTCMTLVideoView {
        let v = RTCMTLVideoView()
        v.videoContentMode = .scaleAspectFill
        v.clipsToBounds = true
        v.backgroundColor = .black
        return v
    }

    func updateUIView(_ view: RTCMTLVideoView, context: Context) {
        if context.coordinator.attached === track { return }
        context.coordinator.attached?.remove(view)
        context.coordinator.attached = track
        track?.add(view)
    }

    static func dismantleUIView(_ view: RTCMTLVideoView, coordinator: Holder) {
        coordinator.attached?.remove(view)
    }
}

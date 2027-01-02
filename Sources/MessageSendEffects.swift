import SwiftUI
import UIKit

private func sendEffectCopy(
    _ zh: String,
    _ en: String,
    _ ru: String
) -> String {
    if Lang.isEnglish { return en }
    if Lang.isRussian { return ru }
    if Lang.isJapanese { return Tr(zh) }
    return zh
}

enum MessageSendEffectTab: String, CaseIterable, Identifiable {
    case screen
    case bubble

    var id: String { rawValue }

    var title: String {
        switch self {
        case .screen:
            return sendEffectCopy("全屏", "Screen", "Экран")
        case .bubble:
            return sendEffectCopy("气泡", "Bubble", "Пузырь")
        }
    }

    var defaultSelection: MessageSendEffectSelection {
        switch self {
        case .screen:
            return .screen(.echo)
        case .bubble:
            return .bubble(.slam)
        }
    }
}

enum BubbleSendEffect: String, CaseIterable, Identifiable {
    case slam
    case loud
    case gentle
    case invisibleInk

    var id: String { rawValue }

    var title: String {
        switch self {
        case .slam:
            return sendEffectCopy("震撼", "Slam", "Удар")
        case .loud:
            return sendEffectCopy("大声", "Loud", "Громко")
        case .gentle:
            return sendEffectCopy("轻柔", "Gentle", "Нежно")
        case .invisibleInk:
            return sendEffectCopy("隐形墨迹", "Invisible Ink", "Невидимые чернила")
        }
    }

    var symbol: String {
        switch self {
        case .slam: return "arrow.down.circle.fill"
        case .loud: return "speaker.wave.3.fill"
        case .gentle: return "wind"
        case .invisibleInk: return "eye.slash.fill"
        }
    }

    var duration: TimeInterval {
        switch self {
        case .slam: return 1.28
        case .loud: return 1.46
        case .gentle: return 1.58
        case .invisibleInk: return 1.52
        }
    }
}

enum MessageSendEffectSelection: Equatable {
    case none
    case screen(StickerFullscreenEffect)
    case fullscreenText
    case bubble(BubbleSendEffect)

    var isNone: Bool {
        if case .none = self { return true }
        return false
    }

    var storageKey: String? {
        switch self {
        case .none:
            return nil
        case .screen(let effect):
            return "screen.\(effect.rawValue)"
        case .fullscreenText:
            return "fullscreenText"
        case .bubble(let effect):
            return "bubble.\(effect.rawValue)"
        }
    }

    init?(storageKey: String) {
        if storageKey == "fullscreenText" {
            self = .fullscreenText
            return
        }
        if storageKey.hasPrefix("screen.") {
            let raw = String(storageKey.dropFirst("screen.".count))
            guard let effect = StickerFullscreenEffect(rawValue: raw) else {
                return nil
            }
            self = .screen(effect)
            return
        }
        if storageKey.hasPrefix("bubble.") {
            let raw = String(storageKey.dropFirst("bubble.".count))
            guard let effect = BubbleSendEffect(rawValue: raw) else {
                return nil
            }
            self = .bubble(effect)
            return
        }
        return nil
    }

    var title: String {
        switch self {
        case .none:
            return sendEffectCopy("无", "None", "Нет")
        case .screen(let effect):
            return effect.effectTitle
        case .fullscreenText:
            return sendEffectCopy("全屏文字", "Full-Screen Text", "Текст на весь экран")
        case .bubble(let effect):
            return effect.title
        }
    }

    var symbol: String {
        switch self {
        case .none:
            return "xmark"
        case .screen(let effect):
            return effect.effectSymbol
        case .fullscreenText:
            return "textformat"
        case .bubble(let effect):
            return effect.symbol
        }
    }
}

extension MessageSendEffectSelection {
    var showcaseAccent: Color {
        switch self {
        case .screen(.echo): return Color(hex: 0x3B9DFF)
        case .screen(.spotlight): return Color(hex: 0x72A7D8)
        case .screen(.balloons): return Color(hex: 0xFF5B88)
        case .screen(.confetti): return Color(hex: 0xF4A321)
        case .screen(.hearts): return Color(hex: 0xFF3C6E)
        case .screen(.lasers): return Color(hex: 0x28C8E8)
        case .screen(.firework): return Color(hex: 0xF28C28)
        case .fullscreenText: return Color(hex: 0x7C6CFF)
        case .bubble(.slam): return Color(hex: 0x4B8DFF)
        case .bubble(.loud): return Color(hex: 0x2F8BFF)
        case .bubble(.gentle): return Color(hex: 0x71B0D9)
        case .bubble(.invisibleInk): return Color(hex: 0x7D8EA3)
        case .screen, .none: return Color(uiColor: .systemBlue)
        }
    }

    var showcaseSubtitle: String {
        switch self {
        case .none:
            return sendEffectCopy(
                "直接发送消息",
                "Send without an effect",
                "Отправить без эффекта"
            )
        case .screen(.echo):
            return sendEffectCopy(
                "消息回响，一圈圈荡开",
                "Your message echoes outward",
                "Сообщение расходится эхом"
            )
        case .screen(.spotlight):
            return sendEffectCopy(
                "一束光落在消息上",
                "A spotlight lands on your message",
                "Луч прожектора освещает сообщение"
            )
        case .screen(.balloons):
            return sendEffectCopy(
                "彩色气球缓缓升起",
                "Colorful balloons rise and drift",
                "Цветные шары поднимаются вверх"
            )
        case .screen(.confetti):
            return sendEffectCopy(
                "礼花从消息中迸发",
                "Confetti bursts from your message",
                "Конфетти взрывается из сообщения"
            )
        case .screen(.hearts):
            return sendEffectCopy(
                "满满爱意涌向屏幕",
                "Hearts rise across the screen",
                "Сердца поднимаются по экрану"
            )
        case .screen(.lasers):
            return sendEffectCopy(
                "霓虹激光划过整屏",
                "Lasers sweep across the screen",
                "Лазеры проносятся по экрану"
            )
        case .screen(.firework):
            return sendEffectCopy(
                "多轮烟花在夜空绽放",
                "Multi-volley fireworks fill the sky",
                "Несколько залпов фейерверка"
            )
        case .screen(.stars):
            return sendEffectCopy(
                "星光在屏幕上闪烁",
                "Starlight shimmers across the screen",
                "Звёзды мерцают по экрану"
            )
        case .screen(.petals):
            return sendEffectCopy(
                "花瓣随风缓缓飘落",
                "Petals drift gently across the screen",
                "Лепестки плавно кружатся"
            )
        case .screen(.rainbow):
            return sendEffectCopy(
                "彩虹划过整片天空",
                "A rainbow arcs across the sky",
                "Радуга проходит по небу"
            )
        case .screen(.gift):
            return sendEffectCopy(
                "礼物盒在消息中打开",
                "A gift opens around your message",
                "Подарок раскрывается вокруг сообщения"
            )
        case .screen(.bubbles):
            return sendEffectCopy(
                "透明气泡轻盈上浮",
                "Crystal bubbles float upward",
                "Прозрачные пузыри поднимаются"
            )
        case .screen(.snow):
            return sendEffectCopy(
                "雪花安静地落满屏幕",
                "Snow settles softly across the screen",
                "Снег тихо ложится на экран"
            )
        case .screen(.music):
            return sendEffectCopy(
                "音符随旋律流动",
                "Music notes flow with the melody",
                "Ноты плывут вместе с мелодией"
            )
        case .screen(.fire):
            return sendEffectCopy(
                "火焰沿屏幕两侧升腾",
                "Flames rise along both edges",
                "Пламя поднимается по краям"
            )
        case .screen(.bomb):
            return sendEffectCopy(
                "礼炮爆开，碎片四散",
                "A burst scatters fragments outward",
                "Залп разбрасывает частицы"
            )
        case .fullscreenText:
            return sendEffectCopy(
                "文字像弹幕铺满屏幕",
                "Your words fill the screen",
                "Текст заполняет весь экран"
            )
        case .bubble(.slam):
            return sendEffectCopy(
                "消息从上方重击落下",
                "Your bubble slams into place",
                "Пузырь резко падает на место"
            )
        case .bubble(.loud):
            return sendEffectCopy(
                "气泡随声波连续震动",
                "Your bubble pulses with sound",
                "Пузырь пульсирует от звука"
            )
        case .bubble(.gentle):
            return sendEffectCopy(
                "轻轻漂浮，柔和掠过",
                "A soft float with a gentle drift",
                "Мягкое плавное покачивание"
            )
        case .bubble(.invisibleInk):
            return sendEffectCopy(
                "轻扫后逐渐显影",
                "Content reveals like invisible ink",
                "Скрытый текст постепенно проявляется"
            )
        }
    }
}

enum MessageSendEffectStore {
    private static let defaultsKey = "chris.message.sendEffects.v1"
    private static let lock = NSLock()

    static func remember(_ selection: MessageSendEffectSelection,
                         chatId: String,
                         messageId: String) {
        guard !chatId.isEmpty, !messageId.isEmpty,
              let raw = selection.storageKey else { return }
        lock.lock()
        defer { lock.unlock() }
        var rows = UserDefaults.standard.dictionary(
            forKey: defaultsKey
        ) as? [String: String] ?? [:]
        rows[key(chatId: chatId, messageId: messageId)] = raw
        if rows.count > 4_096 {
            rows = Dictionary(
                uniqueKeysWithValues: rows.suffix(3_072)
            )
        }
        UserDefaults.standard.set(rows, forKey: defaultsKey)
    }

    static func selection(chatId: String,
                          messageId: String) -> MessageSendEffectSelection? {
        guard !chatId.isEmpty, !messageId.isEmpty else { return nil }
        lock.lock()
        let raw = (
            UserDefaults.standard.dictionary(
                forKey: defaultsKey
            ) as? [String: String]
        )?[key(chatId: chatId, messageId: messageId)]
        lock.unlock()
        return raw.flatMap(MessageSendEffectSelection.init(storageKey:))
    }

    static func remove(chatId: String, messageId: String) {
        guard !chatId.isEmpty, !messageId.isEmpty else { return }
        lock.lock()
        defer { lock.unlock() }
        var rows = UserDefaults.standard.dictionary(
            forKey: defaultsKey
        ) as? [String: String] ?? [:]
        rows.removeValue(forKey: key(chatId: chatId, messageId: messageId))
        UserDefaults.standard.set(rows, forKey: defaultsKey)
    }

    private static func key(chatId: String, messageId: String) -> String {
        chatId + "|" + messageId
    }
}

extension StickerFullscreenEffect {
    static let messageEffectChoices: [StickerFullscreenEffect] = [
        .echo,
        .spotlight,
        .balloons,
        .confetti,
        .hearts,
        .lasers,
        .firework
    ]

    var effectTitle: String {
        switch self {
        case .echo:
            return sendEffectCopy("回声", "Echo", "Эхо")
        case .spotlight:
            return sendEffectCopy("聚光", "Spotlight", "Прожектор")
        case .lasers:
            return sendEffectCopy("激光", "Lasers", "Лазеры")
        case .stars:
            return sendEffectCopy("星光", "Starlight", "Звёзды")
        case .balloons:
            return sendEffectCopy("气球", "Balloons", "Шары")
        case .hearts:
            return sendEffectCopy("爱心", "Hearts", "Сердца")
        case .confetti:
            return sendEffectCopy("礼花", "Confetti", "Конфетти")
        case .firework:
            return sendEffectCopy("烟花", "Fireworks", "Фейерверк")
        case .petals:
            return sendEffectCopy("花瓣", "Petals", "Лепестки")
        case .rainbow:
            return sendEffectCopy("彩虹", "Rainbow", "Радуга")
        case .gift:
            return sendEffectCopy("礼物", "Gift", "Подарок")
        case .bubbles:
            return sendEffectCopy("气泡", "Bubbles", "Пузырьки")
        case .snow:
            return sendEffectCopy("雪花", "Snow", "Снег")
        case .music:
            return sendEffectCopy("音符", "Music", "Музыка")
        case .fire:
            return sendEffectCopy("火焰", "Fire", "Огонь")
        case .bomb:
            return sendEffectCopy("礼炮", "Burst", "Взрыв")
        }
    }

    var effectSymbol: String {
        switch self {
        case .echo: return "quote.bubble.fill"
        case .spotlight: return "light.max"
        case .lasers: return "rays"
        case .stars: return "sparkles"
        case .balloons: return "balloon.fill"
        case .hearts: return "heart.fill"
        case .confetti: return "party.popper.fill"
        case .firework: return "sparkles"
        case .petals: return "leaf.fill"
        case .rainbow: return "rainbow"
        case .gift: return "gift.fill"
        case .bubbles: return "drop.fill"
        case .snow: return "snowflake"
        case .music: return "music.note"
        case .fire: return "flame.fill"
        case .bomb: return "burst.fill"
        }
    }
}

struct SendEffectButton: View {
    let side: CGFloat
    let clearGlass: Bool
    let onTap: () -> Void
    let onLongPress: () -> Void

    @State private var pressed = false
    @State private var longPressed = false
    @State private var pressGeneration = 0

    var body: some View {
        XingyanSendButtonSurface(
            side: side,
            clearGlass: clearGlass,
            imessage: true
        )
        .frame(width: side + 14, height: side + 14)
        .scaleEffect(pressed ? 0.92 : 1)
        .contentShape(Circle())
        .animation(
            .interactiveSpring(response: 0.28, dampingFraction: 0.72),
            value: pressed
        )
        .highPriorityGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard !pressed else { return }
                    pressed = true
                    longPressed = false
                    pressGeneration &+= 1
                    let token = pressGeneration
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                        guard self.pressed,
                              self.pressGeneration == token else { return }
                        self.longPressed = true
                        let feedback = UIImpactFeedbackGenerator(
                            style: .rigid
                        )
                        feedback.prepare()
                        feedback.impactOccurred(intensity: 0.86)
                        self.onLongPress()
                    }
                }
                .onEnded { value in
                    let moved = hypot(
                        value.translation.width,
                        value.translation.height
                    ) > 12
                    let shouldTap = !longPressed && !moved
                    pressGeneration &+= 1
                    pressed = false
                    if shouldTap { onTap() }
                }
        )
        .onDisappear {
            pressGeneration &+= 1
            pressed = false
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Tr("发送"))
        .accessibilityHint(sendEffectCopy(
            "点按发送，长按选择发送效果",
            "Tap to send, or press and hold for effects",
            "Нажмите для отправки или удерживайте для эффекта"
        ))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onTap() }
        .accessibilityAction(named: Text(sendEffectCopy(
            "发送效果",
            "Send with Effect",
            "Эффект отправки"
        ))) {
            onLongPress()
        }
    }
}

struct MessageSendEffectPicker: View {
    @Binding var tab: MessageSendEffectTab
    @Binding var selection: MessageSendEffectSelection
    let previewText: String
    let onCancel: () -> Void
    let onSend: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Namespace private var tabSelectionNS
    @State private var previewReplayToken = 0

    private var options: [MessageSendEffectSelection] {
        switch tab {
        case .screen:
            return StickerFullscreenEffect.messageEffectChoices.map {
                .screen($0)
            } + [.fullscreenText]
        case .bubble:
            return BubbleSendEffect.allCases.map {
                .bubble($0)
            }
        }
    }

    private var resolvedPreviewText: String {
        previewText.isEmpty
            ? sendEffectCopy(
                "今晚一起看烟花",
                "Watch the fireworks tonight",
                "Давай посмотрим фейерверк"
            )
            : previewText
    }

    var body: some View {
        ZStack {
            pickerBackdrop
                .ignoresSafeArea()

            GeometryReader { proxy in
                let landscape =
                    proxy.size.width > proxy.size.height * 1.18
                    && proxy.size.height < 560
                VStack(spacing: 0) {
                    pickerTopBar

                    if landscape {
                        landscapeContent(proxy)
                    } else {
                        portraitContent(proxy)
                    }
                }
                .padding(.top, max(8, L.safeTop))
                .padding(.bottom, max(12, L.safeBottom + 10))
            }
        }
        .transition(
            .asymmetric(
                insertion: .opacity
                    .combined(with: .scale(
                        scale: 0.97,
                        anchor: .bottom
                    ))
                    .combined(with: .offset(y: 22)),
                removal: .opacity.combined(with: .scale(scale: 0.985))
            )
        )
        .zIndex(8)
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onAppear {
            UIApplication.shared.sendAction(
                #selector(UIResponder.resignFirstResponder),
                to: nil,
                from: nil,
                for: nil
            )
        }
    }

    private var pickerBackdrop: some View {
        ZStack {
            NativeUltraThinFrostedSurface(
                shape: AnyShape(Rectangle()),
                showsEdge: false
            )
            Color.dyn(0xF3F3F8, 0x07080B)
            .opacity(scheme == .dark ? 0.94 : 0.90)

            RadialGradient(
                colors: [
                    selection.showcaseAccent.opacity(
                        scheme == .dark ? 0.24 : 0.17
                    ),
                    selection.showcaseAccent.opacity(
                        scheme == .dark ? 0.07 : 0.05
                    ),
                    Color.clear
                ],
                center: .top,
                startRadius: 0,
                endRadius: 560
            )

            LinearGradient(
                colors: [
                    Color.white.opacity(scheme == .dark ? 0.025 : 0.18),
                    Color.clear,
                    Color.black.opacity(scheme == .dark ? 0.24 : 0.08)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .animation(
            .easeInOut(duration: 0.42),
            value: selection
        )
    }

    private var pickerTopBar: some View {
        HStack(spacing: 12) {
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                onCancel()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(C.label)
                    .frame(width: 44, height: 44)
                    .background {
                        pickerGlassFill(
                            shape: AnyShape(Circle()),
                            base: Color.primary.opacity(
                                scheme == .dark ? 0.10 : 0.05
                            ),
                            interactive: true
                        )
                    }
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(Tr("关闭"))

            Spacer(minLength: 8)
            tabSelector
            Spacer(minLength: 8)

            Color.clear
                .frame(width: 44, height: 44)
        }
        .padding(.horizontal, 16)
        .frame(height: 48)
    }

    private func portraitContent(
        _ proxy: GeometryProxy
    ) -> some View {
        let previewHeight = min(
            332,
            max(212, proxy.size.height * 0.34)
        )
        return VStack(spacing: 0) {
            previewCard(height: previewHeight)
                .padding(.horizontal, 16)
                .padding(.top, 12)

            effectCaption
                .padding(.horizontal, 24)
                .padding(.top, 14)

            Spacer(minLength: 10)

            effectRail(compact: false)

            sendButton
                .padding(.horizontal, 20)
                .padding(.top, 16)
        }
    }

    private func landscapeContent(
        _ proxy: GeometryProxy
    ) -> some View {
        HStack(alignment: .center, spacing: 18) {
            previewCard(height: nil)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            VStack(spacing: 0) {
                effectCaption
                    .frame(maxWidth: .infinity, alignment: .leading)
                Spacer(minLength: 10)
                effectRail(compact: true)
                Spacer(minLength: 10)
                sendButton
            }
            .frame(width: min(390, max(300, proxy.size.width * 0.44)))
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }

    private var tabSelector: some View {
        HStack(spacing: 2) {
            ForEach(MessageSendEffectTab.allCases) { item in
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(
                        .interactiveSpring(
                            response: 0.32,
                            dampingFraction: 0.78,
                            blendDuration: 0.04
                        )
                    ) {
                        tab = item
                        selection = item.defaultSelection
                        previewReplayToken &+= 1
                    }
                } label: {
                    Text(item.title)
                        .font(systemTextFont(
                            13.5,
                            tab == item ? .semibold : .medium,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(tab == item ? C.label : C.subLabel)
                        .frame(width: 84, height: 34)
                        .background {
                            if tab == item {
                                Capsule()
                                    .fill(
                                        scheme == .dark
                                            ? Color.white.opacity(0.17)
                                            : Color.white.opacity(0.94)
                                    )
                                    .overlay {
                                        Capsule().stroke(
                                            Color.white.opacity(
                                                scheme == .dark
                                                    ? 0.13
                                                    : 0.72
                                            ),
                                            lineWidth: 0.6
                                        )
                                    }
                                    .shadow(
                                        color: Color.black.opacity(
                                            scheme == .dark ? 0.24 : 0.10
                                        ),
                                        radius: 7,
                                        y: 3
                                    )
                                    .matchedGeometryEffect(
                                        id: "send-effect-tab-selection",
                                        in: tabSelectionNS
                                    )
                            }
                        }
                }
                .buttonStyle(XDesignPressStyle())
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .padding(3)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(Capsule(style: .continuous)),
                interactive: true,
                showsEdge: true,
                clear: false
            )
        }
    }

    @ViewBuilder
    private func previewCard(height: CGFloat?) -> some View {
        let shape = RoundedRectangle(
            cornerRadius: 34,
            style: .continuous
        )
        let card = ZStack {
            shape.fill(Color(hex: 0x080A0F))

            RadialGradient(
                colors: [
                    selection.showcaseAccent.opacity(0.22),
                    selection.showcaseAccent.opacity(0.055),
                    Color.clear
                ],
                center: .top,
                startRadius: 0,
                endRadius: 310
            )
            .clipShape(shape)

            SendEffectLivePreview(
                selection: selection,
                text: resolvedPreviewText,
                replayToken: previewReplayToken
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(
                Color.white.opacity(0.14),
                lineWidth: 0.75
            )
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                previewReplayToken &+= 1
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background {
                        pickerGlassFill(
                            shape: AnyShape(Circle()),
                            base: Color.black.opacity(0.28),
                            interactive: true
                        )
                    }
            }
            .buttonStyle(XDesignPressStyle())
            .accessibilityLabel(sendEffectCopy(
                "重播预览",
                "Replay preview",
                "Повторить предпросмотр"
            ))
            .padding(12)
        }
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.46 : 0.24),
            radius: 24,
            y: 14
        )

        if let height {
            card.frame(height: height)
        } else {
            card.frame(maxHeight: .infinity)
        }
    }

    private func effectChip(
        _ option: MessageSendEffectSelection,
        compact: Bool
    ) -> some View {
        let selected = option == selection
        let tileSize: CGFloat = compact ? 58 : 66
        let itemWidth: CGFloat = compact ? 78 : 88
        let accent = option.showcaseAccent
        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            withAnimation(
                .interactiveSpring(
                    response: 0.30,
                    dampingFraction: 0.76,
                    blendDuration: 0.04
                )
            ) {
                selection = option
                previewReplayToken &+= 1
            }
        } label: {
            VStack(spacing: 7) {
                ZStack {
                    Circle().fill(
                        selected
                            ? accent.opacity(
                                scheme == .dark ? 0.56 : 0.72
                            )
                            : Color.dyn(
                                0xFFFFFF,
                                0x1E2027
                            ).opacity(scheme == .dark ? 0.86 : 0.72)
                    )

                    NativeMediaGlassSurface(
                        shape: AnyShape(Circle()),
                        interactive: true,
                        showsEdge: true,
                        clear: true
                    )

                    Image(systemName: option.symbol)
                        .font(.system(
                            size: compact ? 20 : 23,
                            weight: .semibold
                        ))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(
                            selected ? Color.white : accent
                        )
                }
                .frame(width: tileSize, height: tileSize)
                .overlay {
                    if selected {
                        Circle()
                            .strokeBorder(
                                Color.white.opacity(0.82),
                                lineWidth: 1.2
                            )
                            .padding(2.5)
                    }
                }
                .shadow(
                    color: selected
                        ? accent.opacity(0.46)
                        : Color.black.opacity(
                            scheme == .dark ? 0.22 : 0.10
                        ),
                    radius: selected ? 12 : 6,
                    y: selected ? 6 : 3
                )
                .scaleEffect(selected ? 1.06 : 1)
                .animation(
                    .interactiveSpring(
                        response: 0.28,
                        dampingFraction: 0.74
                    ),
                    value: selected
                )

                Text(option.title)
                    .font(systemTextFont(
                        compact ? 11 : 12,
                        selected ? .semibold : .medium,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(selected ? C.label : C.subLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .frame(width: itemWidth)
            }
            .frame(width: itemWidth)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(option.title)
        .accessibilityValue(option.showcaseSubtitle)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func effectRail(compact: Bool) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: compact ? 7 : 10) {
                ForEach(Array(options.enumerated()), id: \.offset) {
                    _, option in
                    effectChip(option, compact: compact)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 5)
        }
    }

    private var effectCaption: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(selection.title)
                    .font(systemTextFont(
                        21,
                        .bold,
                        relativeTo: .title3
                    ))
                    .tracking(-0.28)
                    .foregroundStyle(C.label)
                    .lineLimit(1)

                Text(selection.showcaseSubtitle)
                    .font(systemTextFont(
                        13,
                        .medium,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }

            Spacer(minLength: 8)

            HStack(spacing: 5) {
                Circle()
                    .fill(Color(uiColor: .systemGreen))
                    .frame(width: 5, height: 5)
                Text(sendEffectCopy(
                    "实时预览",
                    "Live",
                    "Вживую"
                ))
                .font(systemTextFont(
                    10.5,
                    .semibold,
                    relativeTo: .caption2
                ))
                .foregroundStyle(C.subLabel)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background {
                NativeMediaGlassSurface(
                    shape: AnyShape(Capsule()),
                    interactive: false,
                    showsEdge: true,
                    clear: true
                )
            }
        }
    }

    private var sendButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred(
                intensity: 0.78
            )
            onSend()
        } label: {
            HStack(spacing: 8) {
                Text(sendEffectCopy(
                    "发送效果",
                    "Send with Effect",
                    "Отправить с эффектом"
                ))
                Image(systemName: "arrow.up")
                    .font(.system(size: 15, weight: .bold))
            }
            .font(systemTextFont(
                17,
                .semibold,
                relativeTo: .headline
            ))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background {
                ZStack {
                    Capsule().fill(Color(uiColor: .systemBlue))
                    NativeMediaGlassSurface(
                        shape: AnyShape(Capsule(style: .continuous)),
                        interactive: true,
                        showsEdge: true,
                        clear: true
                    )
                }
            }
            .shadow(
                color: Color(uiColor: .systemBlue).opacity(0.34),
                radius: 15,
                y: 8
            )
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(sendEffectCopy(
            "发送效果",
            "Send with Effect",
            "Отправить с эффектом"
        ))
    }

    private func pickerGlassFill(
        shape: AnyShape,
        base: Color,
        interactive: Bool
    ) -> some View {
        ZStack {
            shape.fill(base)
            NativeMediaGlassSurface(
                shape: shape,
                interactive: interactive,
                showsEdge: true,
                clear: true
            )
        }
    }
}

private struct EffectMessageBubble: View {
    let text: String
    var maxWidth: CGFloat = 230
    var fixedWidth: CGFloat? = nil
    var fixedHeight: CGFloat? = nil

    private var lineLimit: Int {
        fixedWidth == nil ? 3 : 6
    }

    var body: some View {
        Group {
            if let fixedWidth, let fixedHeight {
                bubbleText
                    .frame(
                        width: max(
                            1,
                            fixedWidth - ChatFeedMetrics.textHorizontalPadding * 2
                        ),
                        height: max(
                            1,
                            fixedHeight - ChatFeedMetrics.textVerticalPadding * 2
                        ),
                        alignment: .leading
                    )
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
            } else {
                bubbleText
                    .frame(maxWidth: maxWidth, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, ChatFeedMetrics.textHorizontalPadding)
                    .padding(.vertical, ChatFeedMetrics.textVerticalPadding)
            }
        }
        .background(
            BubbleFill(
                mine: true,
                tail: false,
                seed: 0,
                glass: false
            )
        )
        .compositingGroup()
    }

    private var bubbleText: some View {
        Text(text)
            .font(Font(ChatFeedMetrics.bodyFont))
            .foregroundStyle(ChatTheme.mineInk)
            .lineLimit(lineLimit)
            .multilineTextAlignment(.leading)
            .minimumScaleFactor(0.72)
    }
}

private struct SendEffectThumbnailArtwork: View {
    let selection: MessageSendEffectSelection
    let phase: CGFloat

    var body: some View {
        Canvas { context, size in
            drawBackdrop(&context, in: size)
            switch selection {
            case .screen(.echo):
                drawEcho(&context, in: size)
            case .screen(.spotlight):
                drawSpotlight(&context, in: size)
            case .screen(.balloons):
                drawBalloons(&context, in: size)
            case .screen(.confetti):
                drawConfetti(&context, in: size)
            case .screen(.hearts):
                drawHearts(&context, in: size)
            case .screen(.lasers):
                drawLasers(&context, in: size)
            case .screen(.firework):
                drawFirework(&context, in: size)
            case .bubble(.loud):
                drawLoud(&context, in: size)
            case .bubble(.slam):
                drawSlam(&context, in: size)
            case .bubble(.gentle):
                drawGentle(&context, in: size)
            case .bubble(.invisibleInk):
                drawInvisibleInk(&context, in: size)
            default:
                break
            }
        }
        .overlay {
            LinearGradient(
                colors: [
                    Color.white.opacity(0.12),
                    Color.clear,
                    Color.black.opacity(0.18)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var accent: Color {
        switch selection {
        case .screen(.echo): return Color(hex: 0x63C8FF)
        case .screen(.spotlight): return Color(hex: 0xBFE3FF)
        case .screen(.balloons): return Color(hex: 0xFF70A6)
        case .screen(.confetti): return Color(hex: 0xFFC94D)
        case .screen(.hearts): return Color(hex: 0xFF5E86)
        case .screen(.lasers): return Color(hex: 0x68E9FF)
        case .screen(.firework): return Color(hex: 0xFFD56B)
        case .bubble(.loud): return Color(hex: 0x5EABFF)
        case .bubble(.slam): return Color(hex: 0x8FC9FF)
        case .bubble(.gentle): return Color(hex: 0x9ED8FF)
        case .bubble(.invisibleInk): return Color(hex: 0xB7C7D9)
        default: return Color(hex: 0x7E8DFF)
        }
    }

    private func drawBackdrop(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [
                    Color(hex: 0x263046),
                    Color(hex: 0x111724),
                    Color(hex: 0x07090F)
                ]),
                startPoint: .zero,
                endPoint: CGPoint(
                    x: size.width,
                    y: size.height
                )
            )
        )
        let glowCenter = CGPoint(
            x: size.width * 0.5,
            y: size.height * 0.38
        )
        context.fill(
            Path(ellipseIn: CGRect(
                x: -size.width * 0.16,
                y: -size.height * 0.36,
                width: size.width * 1.32,
                height: size.height * 1.54
            )),
            with: .radialGradient(
                Gradient(colors: [
                    accent.opacity(0.46),
                    accent.opacity(0.13),
                    Color.clear
                ]),
                center: glowCenter,
                startRadius: 1,
                endRadius: size.width * 0.68
            )
        )
        context.fill(
            Path(CGRect(
                x: 0,
                y: 0.5,
                width: size.width,
                height: 1
            )),
            with: .color(Color.white.opacity(0.22))
        )
    }

    private func drawEcho(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let main = CGRect(
            x: size.width * 0.16,
            y: size.height * 0.35,
            width: size.width * 0.52,
            height: size.height * 0.34
        )
        for index in (1...3).reversed() {
            let shift = CGFloat(index) * (3.5 + phase * 2.1)
            let rect = main.offsetBy(
                dx: shift,
                dy: -CGFloat(index) * 1.2
            )
            let path = Path(
                roundedRect: rect.insetBy(
                    dx: -CGFloat(index) * 1.2,
                    dy: -CGFloat(index) * 1.1
                ),
                cornerRadius: rect.height * 0.5
            )
            context.stroke(
                path,
                with: .linearGradient(
                    Gradient(colors: [
                        accent.opacity(
                            Double(0.48 - CGFloat(index) * 0.09)
                        ),
                        Color.white.opacity(0.15)
                    ]),
                    startPoint: CGPoint(x: rect.minX, y: rect.minY),
                    endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                ),
                lineWidth: 1.15
            )
        }
        drawBubble(
            &context,
            rect: main,
            tint: accent,
            alpha: 0.96
        )
        for index in 0..<4 {
            let x = size.width * (0.65 + CGFloat(index) * 0.068)
            let alpha = 0.48 - CGFloat(index) * 0.10
            let rect = CGRect(
                x: x,
                y: size.height * 0.40,
                width: 1.7,
                height: size.height * 0.24
            )
            context.fill(
                Path(
                    roundedRect: rect,
                    cornerRadius: 0.85
                ),
                with: .color(accent.opacity(Double(alpha)))
            )
        }
        drawSparkle(
            &context,
            center: CGPoint(x: size.width * 0.84, y: size.height * 0.34),
            side: 6,
            color: .white.opacity(0.80)
        )
    }

    private func drawSpotlight(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let rigY = size.height * 0.16
        let pulse = 0.62 + 0.38 * abs(sin(phase * .pi * 4.2))
        let pools = [
            (CGFloat(0.18), CGFloat(0.28), Color(hex: 0x79C7FF)),
            (CGFloat(0.82), CGFloat(0.72), Color(hex: 0xC2A8FF)),
            (CGFloat(0.50), CGFloat(0.50), Color(hex: 0xE3F4FF))
        ]
        for (sourceX, targetX, tint) in pools {
            var cone = Path()
            cone.move(to: CGPoint(x: size.width * sourceX, y: rigY))
            cone.addLine(to: CGPoint(
                x: size.width * targetX - size.width * 0.24,
                y: size.height * 1.04
            ))
            cone.addLine(to: CGPoint(
                x: size.width * targetX + size.width * 0.24,
                y: size.height * 1.04
            ))
            cone.closeSubpath()
            context.fill(
                cone,
                with: .linearGradient(
                    Gradient(colors: [
                        tint.opacity(Double(0.42 * pulse)),
                        tint.opacity(0.16),
                        Color.clear
                    ]),
                    startPoint: CGPoint(x: size.width * sourceX, y: rigY),
                    endPoint: CGPoint(
                        x: size.width * targetX,
                        y: size.height
                    )
                )
            )
            context.fill(
                Path(ellipseIn: CGRect(
                    x: size.width * targetX - size.width * 0.18,
                    y: size.height * 0.84,
                    width: size.width * 0.36,
                    height: size.height * 0.20
                )),
                with: .radialGradient(
                    Gradient(colors: [
                        tint.opacity(Double(0.38 * pulse)),
                        tint.opacity(0.08),
                        Color.clear
                    ]),
                    center: CGPoint(
                        x: size.width * targetX,
                        y: size.height * 0.94
                    ),
                    startRadius: 1,
                    endRadius: size.width * 0.22
                )
            )
        }
        context.fill(
            Path(CGRect(
                x: size.width * 0.08,
                y: rigY,
                width: size.width * 0.84,
                height: 1.4
            )),
            with: .linearGradient(
                Gradient(colors: [
                    Color.clear,
                    Color.white.opacity(0.38),
                    Color.white.opacity(0.18),
                    Color.white.opacity(0.38),
                    Color.clear
                ]),
                startPoint: CGPoint(x: size.width * 0.08, y: rigY),
                endPoint: CGPoint(x: size.width * 0.92, y: rigY)
            )
        )
        let lampPositions: [CGFloat] = [0.18, 0.50, 0.82]
        for index in 0..<3 {
            let x = size.width * lampPositions[index]
            let flick = index == 1
                ? pulse
                : 0.54 + 0.46 * abs(sin(phase * .pi * (4.8 + CGFloat(index))))
            let halo = CGRect(
                x: x - 7.5,
                y: rigY - 7.5,
                width: 15,
                height: 15
            )
            context.fill(
                Path(ellipseIn: halo),
                with: .radialGradient(
                    Gradient(colors: [
                        Color.white.opacity(Double(0.95 * flick)),
                        accent.opacity(Double(0.50 * flick)),
                        Color.clear
                    ]),
                    center: CGPoint(x: x, y: rigY),
                    startRadius: 0.5,
                    endRadius: 8
                )
            )
            context.fill(
                Path(ellipseIn: CGRect(
                    x: x - 2.1,
                    y: rigY - 2.1,
                    width: 4.2,
                    height: 4.2
                )),
                with: .color(Color.white.opacity(Double(0.96 * flick)))
            )
        }
        let message = CGRect(
            x: size.width * 0.26,
            y: size.height * 0.61,
            width: size.width * 0.48,
            height: size.height * 0.22
        )
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 5))
            layer.fill(
                Path(
                    roundedRect: message.insetBy(dx: -3, dy: -3),
                    cornerRadius: message.height * 0.5
                ),
                with: .color(accent.opacity(Double(0.30 * pulse)))
            )
        }
        drawBubble(
            &context,
            rect: message,
            tint: Color(hex: 0x8AC8FF),
            alpha: 1
        )
        for index in 0..<7 {
            let seed = CGFloat(index)
            let x = size.width
                * (0.28 + CGFloat((index * 29) % 47) / 100)
            let y = size.height
                * (0.24 + CGFloat((index * 37) % 62) / 100)
            context.fill(
                Path(ellipseIn: CGRect(
                    x: x,
                    y: y,
                    width: 1.6,
                    height: 1.6
                )),
                with: .color(
                    Color.white.opacity(
                        Double(0.38 + 0.28 * sin(seed + phase * 9))
                    )
                )
            )
        }
    }

    private func drawBalloons(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let palette: [(CGFloat, CGFloat, UInt32)] = [
            (0.26, 0.48, 0x49B8FF),
            (0.52, 0.36, 0xFF668C),
            (0.74, 0.53, 0xFFB34B),
            (0.63, 0.68, 0x9D7BFF)
        ]
        for (index, item) in palette.enumerated() {
            let float = sin(phase * .pi * 2 + CGFloat(index) * 1.3) * 2.2
            let center = CGPoint(
                x: size.width * item.0,
                y: size.height * item.1 + float
            )
            let bodySize = CGSize(
                width: size.width * (index == 1 ? 0.235 : 0.195),
                height: size.height * (index == 1 ? 0.42 : 0.36)
            )
            let body = CGRect(
                x: center.x - bodySize.width / 2,
                y: center.y - bodySize.height / 2,
                width: bodySize.width,
                height: bodySize.height
            )
            let color = Color(hex: item.2)
            let bodyPath = previewBalloonPath(in: body)

            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 5))
                layer.fill(
                    bodyPath,
                    with: .color(color.opacity(0.38))
                )
            }

            context.fill(
                bodyPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.white.opacity(0.46),
                        color.opacity(0.98),
                        color.opacity(0.68),
                        Color(hex: 0x1A1234).opacity(0.86)
                    ]),
                    startPoint: CGPoint(x: body.minX, y: body.minY),
                    endPoint: CGPoint(x: body.maxX, y: body.maxY)
                )
            )

            context.drawLayer { layer in
                layer.clip(to: bodyPath)
                layer.fill(
                    Path(ellipseIn: CGRect(
                        x: body.minX + body.width * 0.08,
                        y: body.minY + body.height * 0.04,
                        width: body.width * 0.70,
                        height: body.height * 0.60
                    )),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.62),
                            Color.white.opacity(0.16),
                            Color.clear
                        ]),
                        center: CGPoint(
                            x: body.minX + body.width * 0.34,
                            y: body.minY + body.height * 0.28
                        ),
                        startRadius: 0,
                        endRadius: body.width * 0.56
                    )
                )
                layer.fill(
                    Path(ellipseIn: CGRect(
                        x: body.midX - body.width * 0.20,
                        y: body.maxY - body.height * 0.27,
                        width: body.width * 0.46,
                        height: body.height * 0.20
                    )),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.29),
                            Color.clear
                        ]),
                        center: CGPoint(
                            x: body.midX + body.width * 0.02,
                            y: body.maxY - body.height * 0.17
                        ),
                        startRadius: 0,
                        endRadius: body.width * 0.31
                    )
                )
            }

            context.stroke(
                bodyPath,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.white.opacity(0.50),
                        color.opacity(0.26),
                        Color.black.opacity(0.34)
                    ]),
                    startPoint: CGPoint(x: body.minX, y: body.minY),
                    endPoint: CGPoint(x: body.maxX, y: body.maxY)
                ),
                lineWidth: 0.8
            )

            context.fill(
                Path(ellipseIn: CGRect(
                    x: body.minX + body.width * 0.20,
                    y: body.minY + body.height * 0.13,
                    width: body.width * 0.18,
                    height: body.height * 0.30
                )),
                with: .color(Color.white.opacity(0.40))
            )
            context.fill(
                Path(ellipseIn: CGRect(
                    x: body.minX + body.width * 0.30,
                    y: body.minY + body.height * 0.17,
                    width: body.width * 0.055,
                    height: body.height * 0.13
                )),
                with: .color(Color.white.opacity(0.58))
            )

            var knot = Path()
            knot.move(to: CGPoint(
                x: body.midX - 2.2,
                y: body.maxY - 1
            ))
            knot.addLine(to: CGPoint(
                x: body.midX + 2.2,
                y: body.maxY - 1
            ))
            knot.addLine(to: CGPoint(
                x: body.midX,
                y: body.maxY + 3.5
            ))
            knot.closeSubpath()
            context.fill(knot, with: .color(color.opacity(0.88)))
            context.stroke(
                knot,
                with: .color(Color.white.opacity(0.24)),
                lineWidth: 0.55
            )

            var string = Path()
            string.move(to: CGPoint(x: body.midX, y: body.maxY + 3))
            string.addCurve(
                to: CGPoint(
                    x: body.midX + (index.isMultiple(of: 2) ? -4 : 4),
                    y: min(size.height, body.maxY + 13)
                ),
                control1: CGPoint(
                    x: body.midX + 4,
                    y: body.maxY + 7
                ),
                control2: CGPoint(
                    x: body.midX - 3,
                    y: body.maxY + 10
                )
            )
            context.stroke(
                string,
                with: .color(Color.black.opacity(0.18)),
                lineWidth: 1.3
            )
            context.stroke(
                string,
                with: .color(Color.white.opacity(0.46)),
                lineWidth: 0.65
            )

            let reflected = string.applying(
                CGAffineTransform(
                    translationX: index.isMultiple(of: 2) ? 1.2 : -1.2,
                    y: 0
                )
            )
            context.stroke(
                reflected,
                with: .color(Color.white.opacity(0.22)),
                lineWidth: 0.48
            )
        }
        drawSparkle(
            &context,
            center: CGPoint(x: size.width * 0.88, y: size.height * 0.26),
            side: 5.5,
            color: Color.white.opacity(0.82)
        )
    }

    private func previewBalloonPath(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.43),
            control1: CGPoint(
                x: rect.minX + rect.width * 0.24,
                y: rect.maxY - rect.height * 0.02
            ),
            control2: CGPoint(
                x: rect.minX,
                y: rect.minY + rect.height * 0.70
            )
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control1: CGPoint(
                x: rect.minX,
                y: rect.minY + rect.height * 0.16
            ),
            control2: CGPoint(
                x: rect.minX + rect.width * 0.30,
                y: rect.minY
            )
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.43),
            control1: CGPoint(
                x: rect.maxX - rect.width * 0.30,
                y: rect.minY
            ),
            control2: CGPoint(
                x: rect.maxX,
                y: rect.minY + rect.height * 0.16
            )
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY),
            control1: CGPoint(
                x: rect.maxX,
                y: rect.minY + rect.height * 0.70
            ),
            control2: CGPoint(
                x: rect.maxX - rect.width * 0.24,
                y: rect.maxY - rect.height * 0.02
            )
        )
        path.closeSubpath()
        return path
    }

    private func drawConfetti(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let burstCenter = CGPoint(
            x: size.width * 0.50,
            y: size.height * 0.40
        )
        let burstProgress = max(0, min(1, (phase - 0.44) / 0.56))
        let riseProgress = max(0, min(1, phase / 0.56))
        let easedRise = 1 - pow(1 - riseProgress, 3)
        let bubbleRect = CGRect(
            x: size.width * 0.27,
            y: size.height * (0.76 - 0.28 * easedRise),
            width: size.width * 0.46,
            height: size.height * 0.20
        )
        if burstProgress > 0 {
            let glowSize = size.width * (0.24 + burstProgress * 0.36)
            context.fill(
                Path(ellipseIn: CGRect(
                    x: burstCenter.x - glowSize,
                    y: burstCenter.y - glowSize * 0.62,
                    width: glowSize * 2,
                    height: glowSize * 1.24
                )),
                with: .radialGradient(
                    Gradient(colors: [
                        Color.white.opacity(Double(0.82 * (1 - burstProgress * 0.7))),
                        Color(hex: 0xFFD36A).opacity(Double(0.45 * (1 - burstProgress * 0.55))),
                        Color.clear
                    ]),
                    center: burstCenter,
                    startRadius: 1,
                    endRadius: max(8, glowSize)
                )
            )
            let colors: [Color] = [
                Color(hex: 0xFF668B),
                Color(hex: 0xFFD34F),
                Color(hex: 0x5ED2FF),
                Color(hex: 0x64E59E),
                Color(hex: 0xB38AFF),
                Color(hex: 0xFFA55E)
            ]
            for index in 0..<24 {
                let seed = CGFloat(index)
                let angle = seed * 2.399 + 0.24
                let speed = 0.58 + CGFloat((index * 17) % 43) / 100
                let radius = (5 + burstProgress * size.width * 0.56) * speed
                let gravity = burstProgress * burstProgress * size.height * 0.20
                let x = burstCenter.x + cos(angle) * radius
                let y = burstCenter.y + sin(angle) * radius * 0.76 + gravity
                let side = 3.2 + CGFloat(index % 4) * 1.05
                let color = colors[index % colors.count]
                context.drawLayer { layer in
                    layer.translateBy(x: x, y: y)
                    layer.rotate(
                        by: .radians(
                            Double(angle + burstProgress * (5.2 + seed * 0.07))
                        )
                    )
                    if index.isMultiple(of: 3) {
                        var ribbon = Path()
                        ribbon.move(to: CGPoint(x: -side * 1.25, y: 0))
                        ribbon.addCurve(
                            to: CGPoint(x: side * 1.25, y: 0),
                            control1: CGPoint(x: -side * 0.35, y: -side * 0.58),
                            control2: CGPoint(x: side * 0.35, y: side * 0.58)
                        )
                        layer.stroke(
                            ribbon,
                            with: .color(color.opacity(0.94)),
                            lineWidth: 2.0
                        )
                    } else {
                        layer.fill(
                            Path(
                                roundedRect: CGRect(
                                    x: -side * 0.9,
                                    y: -side * 0.48,
                                    width: side * 1.8,
                                    height: side * 0.96
                                ),
                                cornerRadius: 0.9
                            ),
                            with: .color(color.opacity(0.96))
                        )
                        layer.fill(
                            Path(CGRect(
                                x: -side * 0.7,
                                y: -side * 0.38,
                                width: side * 1.35,
                                height: side * 0.18
                            )),
                            with: .color(Color.white.opacity(0.32))
                        )
                    }
                }
            }
        }
        if phase < 0.62 {
            var trail = Path()
            trail.move(to: CGPoint(
                x: bubbleRect.midX,
                y: min(size.height - 1, bubbleRect.maxY + 2)
            ))
            trail.addLine(to: CGPoint(
                x: bubbleRect.midX - 3,
                y: min(size.height - 1, bubbleRect.maxY + 14)
            ))
            trail.addLine(to: CGPoint(
                x: bubbleRect.midX + 4,
                y: min(size.height - 1, bubbleRect.maxY + 10)
            ))
            context.stroke(
                trail,
                with: .color(Color(hex: 0xFFD36A).opacity(0.52)),
                lineWidth: 1.2
            )
        }
        drawBubble(
            &context,
            rect: bubbleRect,
            tint: Color(hex: 0x80BFFF),
            alpha: Double(max(0.14, 1 - burstProgress * 0.86))
        )
        for index in 0..<3 {
            drawSparkle(
                &context,
                center: CGPoint(
                    x: size.width * (0.22 + CGFloat(index) * 0.28),
                    y: size.height * (0.20 + CGFloat(index % 2) * 0.12)
                ),
                side: 3.2 + CGFloat(index),
                color: Color.white.opacity(0.68)
            )
        }
    }

    private func drawHearts(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let pulse = 0.985 + 0.022 * sin(phase * .pi * 4)
        let heartWidth = min(
            size.width * 0.64,
            size.height * 0.58
        ) * pulse
        let heartHeight = heartWidth * 224 / 240
        let heartRect = CGRect(
            x: size.width * 0.50 - heartWidth / 2,
            y: size.height * 0.54 - heartHeight / 2,
            width: heartWidth,
            height: heartHeight
        )

        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 12))
            layer.fill(
                Path(
                    ellipseIn: heartRect.insetBy(
                        dx: -heartWidth * 0.10,
                        dy: -heartHeight * 0.10
                    )
                ),
                with: .color(
                    Color(hex: 0xFF4D78).opacity(0.34)
                )
            )
        }

        let resolvedHeart = context.resolve(
            Image(uiImage: IMessageHeartArt.image)
        )
        context.draw(resolvedHeart, in: heartRect)

        for index in 0..<16 {
            let seed = CGFloat(index)
            let rise = (
                phase * 1.45
                    + seed / 16
            ).truncatingRemainder(dividingBy: 1)
            let x = heartRect.midX
                + sin(rise * .pi * 3.2 + seed * 0.73)
                * heartRect.width * 0.34
            let y = heartRect.midY
                + heartRect.height * 0.10
                - rise * heartRect.height * 1.22
            let side = heartRect.width
                * (0.046 + 0.022 * (0.5 + 0.5 * sin(seed * 1.7)))
            let mote = Self.heartPath(
                center: CGPoint(x: x, y: y),
                side: side
            )
            let warm = index.isMultiple(of: 3)
            context.fill(
                mote,
                with: .color(
                    (warm
                     ? Color(hex: 0xFF8299)
                     : Color(hex: 0xF32654))
                        .opacity(
                            Double(
                                0.34
                                    + 0.44
                                    * (0.5 + 0.5
                                       * sin(seed + phase * 8))
                            )
                        )
                )
            )
        }

        drawSparkle(
            &context,
            center: CGPoint(
                x: heartRect.maxX - heartRect.width * 0.04,
                y: heartRect.minY + heartRect.height * 0.12
            ),
            side: 5,
            color: Color.white.opacity(0.78)
        )
        drawSparkle(
            &context,
            center: CGPoint(
                x: heartRect.minX + heartRect.width * 0.10,
                y: heartRect.minY + heartRect.height * 0.28
            ),
            side: 3.4,
            color: Color(hex: 0xFFD8E5).opacity(0.72)
        )
    }

    private func drawLasers(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let beams: [
            (CGPoint, CGPoint, Color)
        ] = [
            (
                CGPoint(x: 0, y: size.height * 0.22),
                CGPoint(x: size.width * 0.74, y: size.height * 0.74),
                Color(hex: 0xFF4FAE)
            ),
            (
                CGPoint(x: size.width, y: size.height * 0.22),
                CGPoint(x: size.width * 0.26, y: size.height * 0.76),
                Color(hex: 0x54E6FF)
            ),
            (
                CGPoint(x: 0, y: size.height * 0.78),
                CGPoint(x: size.width * 0.82, y: size.height * 0.22),
                Color(hex: 0x8A7BFF)
            ),
            (
                CGPoint(x: size.width, y: size.height * 0.80),
                CGPoint(x: size.width * 0.22, y: size.height * 0.24),
                Color(hex: 0x5FFFC2)
            )
        ]
        for (index, beam) in beams.enumerated() {
            let flutter = 0.78 + 0.22 * sin(phase * .pi * 5 + CGFloat(index))
            var path = Path()
            path.move(to: beam.0)
            path.addLine(to: beam.1)
            context.stroke(
                path,
                with: .color(beam.2.opacity(Double(0.18 * flutter))),
                lineWidth: 10
            )
            context.stroke(
                path,
                with: .color(beam.2.opacity(Double(0.82 * flutter))),
                lineWidth: 3.0
            )
            context.stroke(
                path,
                with: .color(Color.white.opacity(Double(0.90 * flutter))),
                lineWidth: 1.15
            )
            drawSparkle(
                &context,
                center: beam.0,
                side: 7.5,
                color: beam.2.opacity(0.82)
            )
            drawSparkle(
                &context,
                center: beam.1,
                side: 4.4,
                color: Color.white.opacity(0.72)
            )
        }
    }

    private func drawFirework(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let accentColors: [Color] = [
            Color(hex: 0xFF4164),
            Color(hex: 0xFFC857),
            Color(hex: 0xA56BFF),
            Color(hex: 0x4CD7B5),
            Color(hex: 0x58B8FF),
            Color(hex: 0xFF8A4C),
            Color(hex: 0xDDE6F5)
        ]
        let bursts: [(
            center: CGPoint,
            delay: CGFloat,
            color: Color,
            accent: Color,
            style: Int
        )] = [
            (
                CGPoint(x: size.width * 0.16, y: size.height * 0.29),
                0.00,
                accentColors[1],
                accentColors[5],
                0
            ),
            (
                CGPoint(x: size.width * 0.84, y: size.height * 0.25),
                0.20,
                accentColors[2],
                accentColors[4],
                1
            ),
            (
                CGPoint(x: size.width * 0.49, y: size.height * 0.42),
                0.42,
                accentColors[1],
                accentColors[6],
                2
            ),
            (
                CGPoint(x: size.width * 0.26, y: size.height * 0.53),
                0.62,
                accentColors[3],
                accentColors[4],
                3
            ),
            (
                CGPoint(x: size.width * 0.73, y: size.height * 0.49),
                0.82,
                accentColors[0],
                accentColors[5],
                4
            )
        ]
        for (burstIndex, item) in bursts.enumerated() {
            let p = (phase + item.delay)
                .truncatingRemainder(dividingBy: 1)
            let launchEnd: CGFloat = 0.18
            if p < launchEnd {
                let t = p / launchEnd
                let start = CGPoint(
                    x: item.center.x
                        + (item.center.x < size.width * 0.5
                            ? -size.width * 0.07
                            : size.width * 0.06),
                    y: size.height
                )
                var trail = Path()
                trail.move(to: start)
                trail.addQuadCurve(
                    to: item.center,
                    control: CGPoint(
                        x: item.center.x
                            + (item.center.x < size.width * 0.5
                                ? -size.width * 0.12
                                : size.width * 0.10),
                        y: size.height * 0.68
                    )
                )
                context.stroke(
                    trail.trimmedPath(from: 0, to: t),
                    with: .color(
                        item.color.opacity(0.90)
                    ),
                    lineWidth: 1.4
                )
                let head = CGPoint(
                    x: start.x
                        + (item.center.x - start.x) * t,
                    y: start.y
                        + (item.center.y - start.y) * t
                )
                context.fill(
                    Path(
                        ellipseIn: CGRect(
                            x: head.x - 3,
                            y: head.y - 3,
                            width: 6,
                            height: 6
                        )
                    ),
                    with: .color(Color.white.opacity(0.94))
                )
                continue
            }

            let q = (p - launchEnd) / (1 - launchEnd)
            let radius = size.width * (0.032 + q * 0.31)
            let fade = Double(max(0.06, 1 - q * 0.94))
            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 5))
                layer.fill(
                    Path(ellipseIn: CGRect(
                        x: item.center.x - radius * 0.34,
                        y: item.center.y - radius * 0.34,
                        width: radius * 0.68,
                        height: radius * 0.68
                    )),
                    with: .color(item.color.opacity(0.42 * fade))
                )
            }
            let accent = item.accent
            let rayCount = item.style == 1 ? 40 : 24
            if item.style == 4 {
                for index in 0..<32 {
                    let angle = CGFloat(index) * .pi * 2 / 32
                    let sine = sin(angle)
                    let x: CGFloat = 16 * sine * sine * sine
                    let y: CGFloat = 13 * cos(angle)
                        - 5 * cos(angle * 2)
                        - 2 * cos(angle * 3)
                        - cos(angle * 4)
                    let target = CGPoint(
                        x: item.center.x
                            + x / 16 * radius * 0.62,
                        y: item.center.y
                            - y / 17 * radius * 0.60
                            + radius * q * q * 0.10
                    )
                    let start = CGPoint(
                        x: item.center.x + x / 16 * radius * 0.16,
                        y: item.center.y - y / 17 * radius * 0.16
                    )
                    var line = Path()
                    line.move(to: start)
                    line.addLine(to: target)
                    context.stroke(
                        line,
                        with: .color(
                            (index.isMultiple(of: 4)
                                ? Color.white
                                : (index.isMultiple(of: 2)
                                    ? item.color
                                    : accent))
                                .opacity(fade)
                        ),
                        lineWidth: index.isMultiple(of: 4) ? 1.35 : 0.85
                    )
                    context.fill(
                        Path(ellipseIn: CGRect(
                            x: target.x - 1.2,
                            y: target.y - 1.2,
                            width: 2.4,
                            height: 2.4
                        )),
                        with: .color(accent.opacity(fade * 0.9))
                    )
                }
                continue
            }
            for ray in 0..<rayCount {
                let angle = CGFloat(ray) * .pi * 2
                    / CGFloat(rayCount)
                    + CGFloat(burstIndex) * 0.18
                let inner: CGFloat
                let outer: CGFloat
                let gravity: CGFloat
                switch item.style {
                case 1:
                    inner = radius * 0.82
                    outer = radius
                        * (0.98 + CGFloat(ray % 3) * 0.025)
                    gravity = radius * q * q * 0.05
                case 2:
                    inner = radius * 0.12
                    outer = radius
                        * (0.82 + CGFloat((ray * 7) % 5) * 0.05)
                    gravity = radius * q * q * 0.56
                case 3:
                    let innerShell = ray.isMultiple(of: 3)
                    inner = innerShell ? radius * 0.28 : radius * 0.10
                    outer = innerShell
                        ? radius * 0.58
                        : radius * 1.04
                    gravity = radius * q * q * 0.10
                default:
                    inner = radius * 0.16
                    outer = radius
                        * (0.80 + CGFloat((ray * 7) % 5) * 0.055)
                    gravity = radius * q * q * 0.10
                }
                let end = CGPoint(
                    x: item.center.x + cos(angle) * outer,
                    y: item.center.y + sin(angle) * outer + gravity
                )
                let mid = CGPoint(
                    x: item.center.x
                        + cos(angle) * outer * 0.62,
                    y: item.center.y
                        + sin(angle) * outer * 0.62
                        + gravity * 0.34
                )
                var line = Path()
                line.move(to: CGPoint(
                    x: item.center.x + cos(angle) * inner,
                    y: item.center.y + sin(angle) * inner
                ))
                line.addQuadCurve(to: end, control: mid)
                context.stroke(
                    line,
                    with: .color(
                        (ray.isMultiple(of: 5)
                            ? Color.white
                            : (ray.isMultiple(of: 2)
                                ? item.color
                                : accent))
                            .opacity(fade)
                    ),
                    lineWidth: ray.isMultiple(of: 5) ? 1.7 : 0.9
                )
                if ray.isMultiple(of: 3) {
                    context.fill(
                        Path(ellipseIn: CGRect(
                            x: end.x - 1.2,
                            y: end.y - 1.2,
                            width: 2.4,
                            height: 2.4
                        )),
                        with: .color(accent.opacity(fade * 0.76))
                    )
                }
            }
            context.fill(
                Path(ellipseIn: CGRect(
                    x: item.center.x - 2.2,
                    y: item.center.y - 2.2,
                    width: 4,
                    height: 4
                )),
                with: .color(Color.white.opacity(fade))
            )
        }
    }

    private func drawLoud(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let bubble = CGRect(
            x: size.width * 0.14,
            y: size.height * 0.36,
            width: size.width * 0.48,
            height: size.height * 0.29
        )
        drawBubble(
            &context,
            rect: bubble,
            tint: Color(hex: 0x5FAEFF),
            alpha: 0.96
        )
        for index in 0..<4 {
            let rect = CGRect(
                x: size.width * (0.66 + CGFloat(index) * 0.05),
                y: size.height * (0.32 + CGFloat(index) * 0.055),
                width: size.width * 0.22,
                height: size.height * (0.36 - CGFloat(index) * 0.11)
            )
            let path = Path { p in
                p.addArc(
                    center: CGPoint(x: rect.minX, y: rect.midY),
                    radius: rect.height / 2,
                    startAngle: .degrees(-53),
                    endAngle: .degrees(53),
                    clockwise: false
                )
            }
            context.stroke(
                path,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: 0x9ED8FF).opacity(
                            Double(0.85 - CGFloat(index) * 0.14)
                        ),
                        Color(hex: 0x6B8FFF).opacity(
                            Double(0.32 - CGFloat(index) * 0.05)
                        )
                    ]),
                    startPoint: CGPoint(x: rect.minX, y: rect.minY),
                    endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                ),
                lineWidth: 2.1
            )
        }
        for index in 0..<5 {
            let angle = CGFloat(index) * .pi * 2 / 5
            context.fill(
                Path(ellipseIn: CGRect(
                    x: bubble.midX + cos(angle) * 26,
                    y: bubble.midY + sin(angle) * 18,
                    width: 2,
                    height: 2
                )),
                with: .color(Color.white.opacity(0.46))
            )
        }
    }

    private func drawSlam(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let center = CGPoint(x: size.width * 0.50, y: size.height * 0.47)
        for index in 0..<5 {
            let x = size.width * (0.26 + CGFloat(index) * 0.12)
            var line = Path()
            line.move(to: CGPoint(x: x, y: size.height * 0.08))
            line.addLine(to: CGPoint(
                x: x + (x - center.x) * 0.10,
                y: size.height * 0.29
            ))
            context.stroke(
                line,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.white.opacity(0),
                        Color(hex: 0x9ED4FF).opacity(0.72)
                    ]),
                    startPoint: CGPoint(x: x, y: size.height * 0.08),
                    endPoint: CGPoint(x: x, y: size.height * 0.29)
                ),
                lineWidth: 1.4
            )
        }
        let bubble = CGRect(
            x: size.width * 0.25,
            y: size.height * 0.34,
            width: size.width * 0.50,
            height: size.height * 0.26
        )
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 5))
            layer.fill(
                Path(
                    roundedRect: bubble.insetBy(dx: -4, dy: -4),
                    cornerRadius: bubble.height * 0.5
                ),
                with: .color(Color(hex: 0x89C8FF).opacity(0.36))
            )
        }
        drawBubble(
            &context,
            rect: bubble,
            tint: Color(hex: 0x8CCBFF),
            alpha: 1
        )
        for index in 0..<3 {
            let rect = CGRect(
                x: size.width * (0.24 - CGFloat(index) * 0.055),
                y: size.height * (0.76 - CGFloat(index) * 0.016),
                width: size.width * (0.52 + CGFloat(index) * 0.11),
                height: size.height * 0.11
            )
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(
                    Color(hex: 0xA8DAFF)
                        .opacity(Double(0.54 - CGFloat(index) * 0.13))
                ),
                lineWidth: 1.35 - CGFloat(index) * 0.22
            )
        }
        for index in 0..<10 {
            let angle = CGFloat(index) * .pi * 2 / 10
            var ray = Path()
            ray.move(to: CGPoint(
                x: center.x + cos(angle) * size.width * 0.26,
                y: size.height * 0.82 + sin(angle) * size.height * 0.07
            ))
            ray.addLine(to: CGPoint(
                x: center.x + cos(angle) * size.width * 0.33,
                y: size.height * 0.82 + sin(angle) * size.height * 0.11
            ))
            context.stroke(
                ray,
                with: .color(Color.white.opacity(0.40)),
                lineWidth: 1
            )
        }
    }

    private func drawGentle(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let bubble = CGRect(
            x: size.width * 0.29,
            y: size.height * 0.32,
            width: size.width * 0.42,
            height: size.height * 0.28
        )
        let glow = bubble.insetBy(dx: -5, dy: -5)
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 7))
            layer.fill(
                Path(
                    roundedRect: glow,
                    cornerRadius: glow.height * 0.5
                ),
                with: .color(Color(hex: 0x9DD8FF).opacity(0.30))
            )
        }
        drawBubble(
            &context,
            rect: bubble,
            tint: Color(hex: 0xA6DCFF),
            alpha: 0.82
        )
        for index in 0..<3 {
            var breeze = Path()
            let y = size.height * (0.66 + CGFloat(index) * 0.075)
            breeze.move(to: CGPoint(
                x: size.width * (0.12 + CGFloat(index) * 0.04),
                y: y
            ))
            breeze.addCurve(
                to: CGPoint(x: size.width * 0.88, y: y - 2),
                control1: CGPoint(x: size.width * 0.34, y: y - 7),
                control2: CGPoint(x: size.width * 0.66, y: y + 7)
            )
            context.stroke(
                breeze,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.clear,
                        Color(hex: 0xA9DDFF).opacity(0.62),
                        Color.clear
                    ]),
                    startPoint: CGPoint(x: size.width * 0.12, y: y),
                    endPoint: CGPoint(x: size.width * 0.88, y: y)
                ),
                lineWidth: 1.2
            )
        }
        for index in 0..<7 {
            let seed = CGFloat(index)
            let x = size.width * (0.16 + CGFloat((index * 23) % 70) / 100)
            let y = size.height * (0.22 + CGFloat((index * 31) % 60) / 100)
            context.fill(
                Path(ellipseIn: CGRect(x: x, y: y, width: 2.1, height: 2.1)),
                with: .color(
                    Color.white.opacity(
                        Double(0.34 + 0.32 * sin(seed + phase * 7))
                    )
                )
            )
        }
    }

    private func drawInvisibleInk(
        _ context: inout GraphicsContext,
        in size: CGSize
    ) {
        let bubble = CGRect(
            x: size.width * 0.20,
            y: size.height * 0.37,
            width: size.width * 0.60,
            height: size.height * 0.28
        )
        drawBubble(
            &context,
            rect: bubble,
            tint: Color(hex: 0x8998AA),
            alpha: 0.42
        )
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 2.4))
            for index in 0..<24 {
                let seed = CGFloat(index)
                let x = bubble.minX
                    + bubble.width * (0.02 + CGFloat((index * 37) % 97) / 100)
                let y = bubble.minY
                    + bubble.height * (0.02 + CGFloat((index * 53) % 94) / 100)
                let w = 6 + CGFloat(index % 5) * 3.2
                let h = 3.5 + CGFloat(index % 4) * 2.1
                layer.fill(
                    Path(
                        roundedRect: CGRect(
                            x: x - w / 2,
                            y: y - h / 2,
                            width: w,
                            height: h
                        ),
                        cornerRadius: h / 2
                    ),
                    with: .color(
                        Color.dyn(0x15202D, 0xCBD6E3)
                            .opacity(Double(0.18 + CGFloat(index % 3) * 0.06))
                    )
                )
            }
        }
        for index in 0..<14 {
            let seed = CGFloat(index)
            let x = bubble.minX
                + bubble.width * (0.04 + CGFloat((index * 43) % 91) / 100)
            let y = bubble.minY
                + bubble.height * (0.05 + CGFloat((index * 61) % 88) / 100)
            let side = 1.0 + CGFloat(index % 3) * 0.55
            context.fill(
                Path(ellipseIn: CGRect(
                    x: x,
                    y: y,
                    width: side,
                    height: side
                )),
                with: .color(
                    Color.white.opacity(
                        Double(0.36 + 0.34 * abs(sin(seed + phase * 4)))
                    )
                )
            )
        }
        drawSparkle(
            &context,
            center: CGPoint(x: size.width * 0.79, y: size.height * 0.30),
            side: 4.6,
            color: Color.white.opacity(0.66)
        )
    }

    private func drawBubble(
        _ context: inout GraphicsContext,
        rect: CGRect,
        tint: Color,
        alpha: Double
    ) {
        let radius = min(rect.height * 0.48, 18)
        let pill = Path(
            roundedRect: rect,
            cornerRadius: radius
        )
        context.drawLayer { layer in
            layer.opacity = alpha
            layer.fill(
                pill,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: 0x6CC3FF),
                        Color(hex: 0x2E7DE8),
                        Color(hex: 0x1A52B5)
                    ]),
                    startPoint: CGPoint(x: rect.minX, y: rect.minY),
                    endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                )
            )
            layer.stroke(
                pill,
                with: .linearGradient(
                    Gradient(colors: [
                        Color.white.opacity(0.72),
                        tint.opacity(0.28),
                        Color.white.opacity(0.12)
                    ]),
                    startPoint: CGPoint(x: rect.minX, y: rect.minY),
                    endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                ),
                lineWidth: 0.9
            )
            let lineHeight = max(1.3, rect.height * 0.11)
            let first = CGRect(
                x: rect.minX + rect.width * 0.18,
                y: rect.minY + rect.height * 0.31,
                width: rect.width * 0.46,
                height: lineHeight
            )
            let second = CGRect(
                x: rect.minX + rect.width * 0.18,
                y: rect.minY + rect.height * 0.57,
                width: rect.width * 0.30,
                height: lineHeight
            )
            layer.fill(
                Path(
                    roundedRect: first,
                    cornerRadius: lineHeight / 2
                ),
                with: .color(Color.white.opacity(0.83))
            )
            layer.fill(
                Path(
                    roundedRect: second,
                    cornerRadius: lineHeight / 2
                ),
                with: .color(Color.white.opacity(0.54))
            )
        }
    }

    private func drawSparkle(
        _ context: inout GraphicsContext,
        center: CGPoint,
        side: CGFloat,
        color: Color
    ) {
        var path = Path()
        path.move(to: CGPoint(x: center.x, y: center.y - side))
        path.addQuadCurve(
            to: CGPoint(x: center.x + side, y: center.y),
            control: center
        )
        path.addQuadCurve(
            to: CGPoint(x: center.x, y: center.y + side),
            control: center
        )
        path.addQuadCurve(
            to: CGPoint(x: center.x - side, y: center.y),
            control: center
        )
        path.addQuadCurve(
            to: CGPoint(x: center.x, y: center.y - side),
            control: center
        )
        path.closeSubpath()
        context.fill(path, with: .color(color))
    }

    fileprivate static func heartPath(
        center: CGPoint,
        side: CGFloat
    ) -> Path {
        var path = Path()
        path.move(to: CGPoint(
            x: center.x,
            y: center.y + side * 0.46
        ))
        path.addCurve(
            to: CGPoint(
                x: center.x - side * 0.48,
                y: center.y - side * 0.08
            ),
            control1: CGPoint(
                x: center.x - side * 0.20,
                y: center.y + side * 0.30
            ),
            control2: CGPoint(
                x: center.x - side * 0.58,
                y: center.y + side * 0.18
            )
        )
        path.addCurve(
            to: CGPoint(
                x: center.x,
                y: center.y - side * 0.18
            ),
            control1: CGPoint(
                x: center.x - side * 0.46,
                y: center.y - side * 0.34
            ),
            control2: CGPoint(
                x: center.x - side * 0.12,
                y: center.y - side * 0.40
            )
        )
        path.addCurve(
            to: CGPoint(
                x: center.x + side * 0.48,
                y: center.y - side * 0.08
            ),
            control1: CGPoint(
                x: center.x + side * 0.12,
                y: center.y - side * 0.40
            ),
            control2: CGPoint(
                x: center.x + side * 0.46,
                y: center.y - side * 0.34
            )
        )
        path.addCurve(
            to: CGPoint(
                x: center.x,
                y: center.y + side * 0.46
            ),
            control1: CGPoint(
                x: center.x + side * 0.58,
                y: center.y + side * 0.18
            ),
            control2: CGPoint(
                x: center.x + side * 0.20,
                y: center.y + side * 0.30
            )
        )
        path.closeSubpath()
        return path
    }
}

private struct SendEffectLivePreview: View {
    let selection: MessageSendEffectSelection
    let text: String
    let replayToken: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var playbackRevision = UUID()
    @State private var playbackOwnerKey = ""
    @State private var stickerPlayback: StickerEffectPlayback?
    @State private var bubblePlayback: BubbleSendEffectPlayback?
    @State private var atmospherePulse: FireworkAtmospherePulse?
    @State private var fullscreenTextPlayback:
        FullscreenTextEffectPlayback?
    @State private var textEntered = false
    @State private var textExited = false
    @State private var replayTask: Task<Void, Never>?

    private var playbackKey: String {
        [
            selection.storageKey ?? "none",
            String(replayToken),
            text,
            playbackRevision.uuidString
        ].joined(separator: "|")
    }

    private var showsEffectAtmosphere: Bool {
        guard case .screen(let effect) = selection else { return false }
        return effect == .firework || effect == .bomb || effect == .fire
    }

    private var effectAtmosphereDuration: TimeInterval {
        if case .screen(let effect) = selection {
            return effect.duration
        }
        return 0
    }

    var body: some View {
        let key = playbackKey
        GeometryReader { proxy in
            ZStack {
                if playbackOwnerKey == key,
                   showsEffectAtmosphere {
                    FireworkAtmosphereOverlay(
                        pulse: atmospherePulse,
                        active: true,
                        duration: effectAtmosphereDuration
                    )
                    .frame(
                        width: proxy.size.width,
                        height: proxy.size.height
                    )
                    .clipped()
                }
                if playbackOwnerKey == key {
                    switch selection {
                    case .screen:
                        if let playback = stickerPlayback {
                            StickerEffectStageRepresentable(
                                playback: playback,
                                onAtmosphere: { pulse in
                                    guard showsEffectAtmosphere else {
                                        return
                                    }
                                    atmospherePulse = pulse
                                }
                            ) { _ in
                                scheduleReplay(for: key)
                            }
                            .frame(
                                width: proxy.size.width,
                                height: proxy.size.height
                            )
                            .clipped()
                        }
                    case .fullscreenText:
                        if let playback = fullscreenTextPlayback {
                            FullscreenTextEffectStage(
                                playback: playback,
                                entered: textEntered,
                                exited: textExited,
                                animated: !reduceMotion
                            )
                            .frame(
                                width: proxy.size.width,
                                height: proxy.size.height
                            )
                            .clipped()
                        }
                    case .bubble:
                        if let playback = bubblePlayback {
                            BubbleSendEffectOverlay(
                                playback: playback,
                                preview: true
                            ) { _ in
                                scheduleReplay(for: key)
                            }
                            .frame(
                                width: proxy.size.width,
                                height: proxy.size.height
                            )
                            .clipped()
                        }
                    case .none:
                        EffectMessageBubble(text: text)
                            .opacity(0.94)
                    }
                } else {
                    Color.clear
                }
            }
            .frame(
                width: proxy.size.width,
                height: proxy.size.height
            )
        }
        .task(id: key) {
            await preparePlayback(for: key)
        }
        .onDisappear {
            replayTask?.cancel()
            replayTask = nil
        }
    }

    @MainActor
    private func preparePlayback(for key: String) async {
        replayTask?.cancel()
        replayTask = nil
        playbackOwnerKey = ""
        stickerPlayback = nil
        bubblePlayback = nil
        atmospherePulse = nil
        fullscreenTextPlayback = nil
        textEntered = false
        textExited = false

        await Task.yield()
        guard !Task.isCancelled, playbackKey == key else { return }

        switch selection {
        case .screen(let effect):
            var playback = StickerEffectPlayback(effect: effect)
            playback.text = text
            playback.playsFeedback = false
            stickerPlayback = playback
            playbackOwnerKey = key
        case .bubble(let effect):
            bubblePlayback = BubbleSendEffectPlayback(
                id: UUID(),
                effect: effect,
                frame: nil,
                text: text
            )
            playbackOwnerKey = key
        case .fullscreenText:
            let playback = FullscreenTextEffectPlayback(text: text)
            fullscreenTextPlayback = playback
            playbackOwnerKey = key
            try? await Task.sleep(nanoseconds: 18_000_000)
            guard !Task.isCancelled, playbackKey == key else { return }
            if reduceMotion {
                textEntered = true
            } else {
                withAnimation(
                    .interactiveSpring(
                        response: 0.46,
                        dampingFraction: 0.76,
                        blendDuration: 0.04
                    )
                ) {
                    textEntered = true
                }
            }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled, playbackKey == key else { return }
            if reduceMotion {
                textExited = true
            } else {
                withAnimation(.easeIn(duration: 0.34)) {
                    textExited = true
                }
            }
            try? await Task.sleep(nanoseconds: 360_000_000)
            guard !Task.isCancelled, playbackKey == key else { return }
            scheduleReplay(for: key)
        case .none:
            playbackOwnerKey = key
        }
    }

    private func scheduleReplay(for key: String) {
        guard !reduceMotion else { return }
        replayTask?.cancel()
        replayTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 420_000_000)
            guard !Task.isCancelled, playbackKey == key else { return }
            playbackRevision = UUID()
        }
    }

}

private struct SendEffectPreviewArtwork: View {
    let selection: MessageSendEffectSelection
    let phase: CGFloat

    var body: some View {
        Canvas { context, size in
            render(&context, in: size)
        }
    }

    private func render(_ context: inout GraphicsContext, in size: CGSize) {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        switch selection {
            case .screen(.echo):
                for index in 0..<3 {
                    let p = (phase + CGFloat(index) * 0.22)
                        .truncatingRemainder(dividingBy: 1)
                    let scale = 1 + p * 0.42
                    let rect = CGRect(
                        x: center.x - 112 * scale,
                        y: center.y - 37 * scale,
                        width: 224 * scale,
                        height: 74 * scale
                    )
                    context.stroke(
                        Path(roundedRect: rect, cornerRadius: 27),
                        with: .color(
                            Color(uiColor: .systemBlue)
                                .opacity(0.30 * (1 - p))
                        ),
                        lineWidth: 2.2
                    )
                }
            case .screen(.spotlight):
                var beam = Path()
                beam.move(to: CGPoint(x: size.width * 0.46, y: 18))
                beam.addLine(to: CGPoint(x: center.x - 176, y: center.y + 118))
                beam.addLine(to: CGPoint(x: center.x + 176, y: center.y + 118))
                beam.addLine(to: CGPoint(x: size.width * 0.54, y: 18))
                beam.closeSubpath()
                context.fill(
                    beam,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.38),
                            Color(hex: 0x9FD9FF).opacity(0.20),
                            Color.clear
                        ]),
                        startPoint: CGPoint(x: center.x, y: 18),
                        endPoint: CGPoint(x: center.x, y: center.y + 120)
                    )
                )
                let flicker = 0.52 + 0.48 * abs(sin(phase * .pi * 4.2))
                let targetX = center.x + sin(phase * .pi * 1.4) * 78
                var core = Path()
                core.move(to: CGPoint(x: size.width * 0.49, y: 18))
                core.addLine(to: CGPoint(x: targetX - 34, y: center.y + 96))
                core.addLine(to: CGPoint(x: targetX + 34, y: center.y + 96))
                core.addLine(to: CGPoint(x: size.width * 0.51, y: 18))
                core.closeSubpath()
                context.fill(
                    core,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color.white.opacity(Double(0.52 * flicker)),
                            Color(hex: 0x74C2FF).opacity(Double(0.22 * flicker)),
                            Color.clear
                        ]),
                        startPoint: CGPoint(x: center.x, y: 18),
                        endPoint: CGPoint(x: targetX, y: center.y + 100)
                    )
                )
                let lampCenter = CGPoint(x: size.width * 0.5, y: 16)
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: lampCenter.x - 5,
                        y: lampCenter.y - 5,
                        width: 10,
                        height: 10
                    )),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color.white.opacity(Double(flicker)),
                            Color(hex: 0x82CEFF).opacity(0.38),
                            Color.clear
                        ]),
                        center: lampCenter,
                        startRadius: 0,
                        endRadius: 10
                    )
                )
            case .screen(.balloons):
                let colors: [Color] = [
                    Color(hex: 0xFF5D73), Color(hex: 0xFFB340),
                    Color(hex: 0x48B5FF), Color(hex: 0xA76BFF),
                    Color(hex: 0x42D98B), Color(hex: 0xFF70A6)
                ]
                for index in 0..<9 {
                    let f = CGFloat(index)
                    let drift = (phase + f * 0.13)
                        .truncatingRemainder(dividingBy: 1)
                    let x = 38 + CGFloat((index * 47) % 280)
                        + sin(drift * .pi * 2 + f) * 9
                    let y = size.height + 34 - drift * (size.height + 70)
                    let bump: CGFloat = index.isMultiple(of: 3)
                        ? 1.10
                        : 1.0
                    let rect = CGRect(
                        x: x - 12 * bump,
                        y: y - 16 * bump,
                        width: 24 * bump,
                        height: 30 * bump
                    )
                    let color = colors[index % colors.count]
                    let body = Path(ellipseIn: rect)
                    context.drawLayer { layer in
                        layer.addFilter(.blur(radius: 4))
                        layer.fill(
                            body,
                            with: .color(color.opacity(0.34))
                        )
                    }
                    context.fill(
                        body,
                        with: .linearGradient(
                            Gradient(colors: [
                                Color.white.opacity(0.48),
                                color.opacity(0.96),
                                color.opacity(0.62),
                                Color(hex: 0x1A1234).opacity(0.82)
                            ]),
                            startPoint: CGPoint(
                                x: rect.minX,
                                y: rect.minY
                            ),
                            endPoint: CGPoint(
                                x: rect.maxX,
                                y: rect.maxY
                            )
                        )
                    )
                    context.fill(
                        Path(ellipseIn: CGRect(
                            x: rect.minX + rect.width * 0.20,
                            y: rect.minY + rect.height * 0.13,
                            width: rect.width * 0.18,
                            height: rect.height * 0.30
                        )),
                        with: .color(Color.white.opacity(0.52))
                    )
                    context.stroke(
                        body,
                        with: .color(Color.white.opacity(0.20)),
                        lineWidth: 0.65
                    )

                    var knot = Path()
                    knot.move(to: CGPoint(x: rect.midX - 1.8, y: rect.maxY))
                    knot.addLine(to: CGPoint(x: rect.midX + 1.8, y: rect.maxY))
                    knot.addLine(to: CGPoint(x: rect.midX, y: rect.maxY + 3.2))
                    knot.closeSubpath()
                    context.fill(knot, with: .color(color.opacity(0.86)))

                    var string = Path()
                    string.move(to: CGPoint(x: rect.midX, y: rect.maxY + 3))
                    string.addCurve(
                        to: CGPoint(x: rect.midX + (index.isMultiple(of: 2) ? -3 : 3),
                                    y: min(size.height, rect.maxY + 17)),
                        control1: CGPoint(x: rect.midX + 3, y: rect.maxY + 8),
                        control2: CGPoint(x: rect.midX - 2, y: rect.maxY + 12)
                    )
                    context.stroke(
                        string,
                        with: .color(Color.black.opacity(0.18)),
                        lineWidth: 1.1
                    )
                    context.stroke(
                        string,
                        with: .color(Color.white.opacity(0.42)),
                        lineWidth: 0.55
                    )
                }
            case .screen(.confetti):
                let colors: [Color] = [
                    Color(hex: 0xFF5D73), Color(hex: 0xFFD60A),
                    Color(hex: 0x5E5CE6), Color(hex: 0x32D583),
                    Color(hex: 0xFF9F0A), Color(hex: 0x64D2FF)
                ]
                let burstCenter = CGPoint(
                    x: center.x,
                    y: size.height * 0.35
                )
                let burstProgress = max(0, min(1, (phase - 0.38) / 0.62))
                let pulseSize = size.width * (0.10 + burstProgress * 0.26)
                if phase >= 0.38 {
                    context.fill(
                        Path(ellipseIn: CGRect(
                            x: burstCenter.x - pulseSize,
                            y: burstCenter.y - pulseSize * 0.72,
                            width: pulseSize * 2,
                            height: pulseSize * 1.44
                        )),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color.white.opacity(Double(0.70 * (1 - burstProgress * 0.76))),
                                Color(hex: 0xFFD45F).opacity(Double(0.32 * (1 - burstProgress * 0.64))),
                                Color.clear
                            ]),
                            center: burstCenter,
                            startRadius: 1,
                            endRadius: max(12, pulseSize)
                        )
                    )
                }
                for index in 0..<46 {
                    let f = CGFloat(index)
                    let angle = f * 2.399 + 0.31
                    let speed = 0.56 + CGFloat((index * 29) % 51) / 100
                    let radius = 18 + burstProgress * size.width * 0.44 * speed
                    let gravity = burstProgress * burstProgress * 112
                    let x = burstCenter.x + cos(angle) * radius
                    let y = burstCenter.y
                        + sin(angle) * radius * 0.72
                        + gravity
                    let angle2 = angle + burstProgress * (5.4 + f * 0.07)
                    context.drawLayer { layer in
                        layer.translateBy(x: x, y: y)
                        layer.rotate(by: .radians(Double(angle2)))
                        let w: CGFloat = index.isMultiple(of: 3) ? 8 : 5
                        if index.isMultiple(of: 4) {
                            var ribbon = Path()
                            ribbon.move(to: CGPoint(x: -w, y: 0))
                            ribbon.addCurve(
                                to: CGPoint(x: w, y: 0),
                                control1: CGPoint(x: -w * 0.25, y: -w * 0.72),
                                control2: CGPoint(x: w * 0.25, y: w * 0.72)
                            )
                            layer.stroke(
                                ribbon,
                                with: .color(
                                    colors[index % colors.count]
                                        .opacity(0.90)
                                ),
                                lineWidth: 2.7
                            )
                        } else {
                            layer.fill(
                                Path(
                                    roundedRect: CGRect(
                                        x: -w / 2,
                                        y: -5,
                                        width: w,
                                        height: 10
                                    ),
                                    cornerRadius: 1.2
                                ),
                                with: .color(
                                    colors[index % colors.count]
                                        .opacity(0.92)
                                )
                            )
                            layer.fill(
                                Path(CGRect(
                                    x: -w * 0.38,
                                    y: -4,
                                    width: w * 0.80,
                                    height: 1.5
                                )),
                                with: .color(Color.white.opacity(0.32))
                            )
                        }
                    }
                }
            case .screen(.hearts):
                let pulse = 0.985 + 0.022 * sin(phase * .pi * 4)
                let heartWidth = min(
                    size.width * 0.64,
                    size.height * 0.58
                ) * pulse
                let heartHeight = heartWidth * 224 / 240
                let heartRect = CGRect(
                    x: center.x - heartWidth / 2,
                    y: center.y - heartHeight / 2,
                    width: heartWidth,
                    height: heartHeight
                )
                context.drawLayer { layer in
                    layer.addFilter(.blur(radius: 11))
                    layer.fill(
                        Path(
                            ellipseIn: heartRect.insetBy(
                                dx: -heartWidth * 0.10,
                                dy: -heartHeight * 0.10
                            )
                        ),
                        with: .color(Color(hex: 0xFF4D78).opacity(0.34))
                    )
                }
                let resolvedHeart = context.resolve(
                    Image(uiImage: IMessageHeartArt.image)
                )
                context.draw(resolvedHeart, in: heartRect)
                for index in 0..<14 {
                    let seed = CGFloat(index)
                    let rise = (
                        phase * 1.45 + seed / 14
                    ).truncatingRemainder(dividingBy: 1)
                    let wave = sin(
                        rise * .pi * 3.2 + seed * 0.73
                    )
                    let x: CGFloat = heartRect.midX
                        + wave * heartRect.width * 0.34
                    let y = heartRect.midY
                        + heartRect.height * 0.10
                        - rise * heartRect.height * 1.22
                    let sideWave: CGFloat = 0.5
                        + 0.5 * sin(seed * 1.7)
                    let side: CGFloat = heartRect.width
                        * (0.046 + 0.022 * sideWave)
                    let mote = SendEffectThumbnailArtwork.heartPath(
                        center: CGPoint(x: x, y: y),
                        side: side
                    )
                    let baseColor = index.isMultiple(of: 3)
                        ? Color(hex: 0xFF8299)
                        : Color(hex: 0xF32654)
                    let pulse: CGFloat = 0.5
                        + 0.5 * sin(seed + phase * 8)
                    let alpha = Double(0.34 + 0.44 * pulse)
                    context.fill(
                        mote,
                        with: .color(
                            baseColor.opacity(alpha)
                        )
                    )
                }
            case .screen(.lasers):
                let edges = [
                    CGPoint(x: 0, y: 16),
                    CGPoint(x: size.width, y: 16),
                    CGPoint(x: 0, y: size.height - 12),
                    CGPoint(x: size.width, y: size.height - 12)
                ]
                for (index, point) in edges.enumerated() {
                    var path = Path()
                    path.move(to: point)
                    path.addLine(to: center)
                    let color = index.isMultiple(of: 2)
                        ? Color(hex: 0xFF4D8D)
                        : Color(hex: 0x54C7FF)
                    context.stroke(
                        path,
                        with: .color(color.opacity(0.16 + 0.12 * phase)),
                        lineWidth: 9
                    )
                    context.stroke(
                        path,
                        with: .color(color.opacity(0.72 + 0.20 * phase)),
                        lineWidth: 1.8
                    )
                }
            case .screen(.firework):
                let bursts = [
                    (
                        CGPoint(x: size.width * 0.18, y: size.height * 0.31),
                        Color(hex: 0xFFD66B),
                        Color(hex: 0xFF8A4C),
                        0
                    ),
                    (
                        CGPoint(x: size.width * 0.82, y: size.height * 0.27),
                        Color(hex: 0xB083FF),
                        Color(hex: 0x76C9FF),
                        1
                    ),
                    (
                        CGPoint(x: size.width * 0.48, y: size.height * 0.42),
                        Color(hex: 0xFFD66B),
                        Color(hex: 0xFFF0C5),
                        2
                    ),
                    (
                        CGPoint(x: size.width * 0.25, y: size.height * 0.54),
                        Color(hex: 0x66E1C2),
                        Color(hex: 0x76C9FF),
                        3
                    ),
                    (
                        CGPoint(x: size.width * 0.73, y: size.height * 0.50),
                        Color(hex: 0xFF5675),
                        Color(hex: 0xFFA0B6),
                        4
                    )
                ]
                for (burstIndex, item) in bursts.enumerated() {
                    let burst = item.0
                    let color = item.1
                    let accent = item.2
                    let style = item.3
                    let p = (phase + CGFloat(burstIndex) * 0.28)
                        .truncatingRemainder(dividingBy: 1)
                    let radius = 16 + p * 64
                    let fade = Double(max(0.06, 1 - p * 0.90))
                    if style == 4 {
                        for ray in 0..<30 {
                            let angle = CGFloat(ray) * .pi * 2 / 30
                            let sine = sin(angle)
                            let x: CGFloat = 16 * sine * sine * sine
                            let y: CGFloat = 13 * cos(angle)
                                - 5 * cos(angle * 2)
                                - 2 * cos(angle * 3)
                                - cos(angle * 4)
                            let target = CGPoint(
                                x: burst.x + x / 16 * radius * 0.62,
                                y: burst.y - y / 17 * radius * 0.60
                            )
                            var path = Path()
                            path.move(to: burst)
                            path.addLine(to: target)
                            context.stroke(
                                path,
                                with: .color(
                                    (ray.isMultiple(of: 3)
                                        ? Color.white
                                        : (ray.isMultiple(of: 2)
                                            ? color
                                            : accent))
                                        .opacity(fade)
                                ),
                                lineWidth: 1.4
                            )
                        }
                        continue
                    }
                    for ray in 0..<24 {
                        let angle = CGFloat(ray) * .pi * 2 / 24
                        let inner: CGFloat
                        let outer: CGFloat
                        let gravity: CGFloat
                        switch style {
                        case 1:
                            inner = radius * 0.82
                            outer = radius
                            gravity = radius * p * p * 0.05
                        case 2:
                            inner = radius * 0.14
                            outer = radius * 0.94
                            gravity = radius * p * p * 0.54
                        case 3:
                            let innerShell = ray.isMultiple(of: 3)
                            inner = innerShell
                                ? radius * 0.26
                                : radius * 0.10
                            outer = innerShell
                                ? radius * 0.58
                                : radius
                            gravity = radius * p * p * 0.10
                        default:
                            inner = radius * 0.18
                            outer = radius * 0.94
                            gravity = radius * p * p * 0.10
                        }
                        var path = Path()
                        path.move(to: CGPoint(
                            x: burst.x + cos(angle) * inner,
                            y: burst.y + sin(angle) * inner
                        ))
                        path.addLine(to: CGPoint(
                            x: burst.x + cos(angle) * outer,
                            y: burst.y + sin(angle) * outer + gravity
                        ))
                        context.stroke(
                            path,
                            with: .color(
                                (ray.isMultiple(of: 2)
                                    ? color
                                    : accent)
                                    .opacity(fade)
                            ),
                            lineWidth: ray.isMultiple(of: 5) ? 2 : 1.25
                        )
                    }
                }
            case .bubble(.loud):
                for index in 0..<4 {
                    let p = (phase + CGFloat(index) * 0.18)
                        .truncatingRemainder(dividingBy: 1)
                    let scale = 1 + p * 0.36
                    let rect = CGRect(
                        x: center.x - 112 * scale,
                        y: center.y - 38 * scale,
                        width: 224 * scale,
                        height: 76 * scale
                    )
                    context.stroke(
                        Path(roundedRect: rect, cornerRadius: 28),
                        with: .color(
                            Color(uiColor: .systemBlue)
                                .opacity(0.34 * (1 - p))
                        ),
                        lineWidth: 2.2
                    )
                }
            case .bubble(.slam):
                for index in 0..<14 {
                    let angle = CGFloat(index) * .pi * 2 / 14
                    let inner = 96 + phase * 8
                    let outer = inner + 16 + phase * 22
                    var path = Path()
                    path.move(to: CGPoint(
                        x: center.x + cos(angle) * inner,
                        y: center.y + sin(angle) * inner
                    ))
                    path.addLine(to: CGPoint(
                        x: center.x + cos(angle) * outer,
                        y: center.y + sin(angle) * outer
                    ))
                    context.stroke(
                        path,
                        with: .color(Color.white.opacity(0.34 * (1 - phase))),
                        lineWidth: 2.2
                    )
                }
            case .bubble(.gentle):
                for index in 0..<8 {
                    let angle = CGFloat(index) * 1.71
                    let radius = 76 + phase * 34
                    let point = CGPoint(
                        x: center.x + cos(angle) * radius,
                        y: center.y + sin(angle) * radius * 0.66 - phase * 18
                    )
                    context.fill(
                        Path(ellipseIn: CGRect(
                            x: point.x - 2.5,
                            y: point.y - 2.5,
                            width: 5,
                            height: 5
                        )),
                        with: .color(
                            Color.white.opacity(0.60 * (1 - phase * 0.45))
                        )
                    )
                }
            case .bubble(.invisibleInk):
                for index in 0..<12 {
                    let angle = CGFloat(index) * 1.73
                    let radius = 48 + CGFloat(index % 4) * 10
                    let rect = CGRect(
                        x: center.x + cos(angle) * radius - 24,
                        y: center.y + sin(angle) * radius * 0.52 - 12,
                        width: 48 + CGFloat(index % 3) * 14,
                        height: 24 + CGFloat(index % 2) * 10
                    )
                    context.fill(
                        Path(roundedRect: rect, cornerRadius: rect.height / 2),
                        with: .color(
                            Color.dyn(0x3D4652, 0xB8C4D2)
                                .opacity(0.22 * (1 - phase * 0.70))
                        )
                    )
                }
        default:
            break
        }
    }
}

struct FullscreenTextEffectPlayback: Equatable {
    let id: UUID
    let text: String
    let origin: CGPoint?

    init(
        id: UUID = UUID(),
        text: String,
        origin: CGPoint? = nil
    ) {
        self.id = id
        self.text = text
        self.origin = origin
    }
}

struct FullscreenTextEffectOverlay: View {
    let playback: FullscreenTextEffectPlayback
    let onFinished: (UUID) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var entered = false
    @State private var exited = false

    var body: some View {
        FullscreenTextEffectStage(
            playback: playback,
            entered: entered,
            exited: exited,
            animated: !reduceMotion
        )
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: playback.id) {
            entered = false
            exited = false
            try? await Task.sleep(nanoseconds: 18_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(
                .interactiveSpring(
                    response: 0.46,
                    dampingFraction: 0.76,
                    blendDuration: 0.04
                )
            ) {
                entered = true
            }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.34)) {
                exited = true
            }
            try? await Task.sleep(nanoseconds: 360_000_000)
            guard !Task.isCancelled else { return }
            onFinished(playback.id)
        }
    }
}

private struct FullscreenTextEffectStage: View {
    let playback: FullscreenTextEffectPlayback
    let entered: Bool
    let exited: Bool
    let animated: Bool

    var body: some View {
        GeometryReader { proxy in
            let globalOrigin = proxy.frame(in: .global).origin
            let start = playback.origin.map {
                CGPoint(
                    x: $0.x - globalOrigin.x,
                    y: $0.y - globalOrigin.y
                )
            } ?? CGPoint(
                x: proxy.size.width * 0.72,
                y: proxy.size.height - 148
            )
            let startOffset = CGSize(
                width: start.x - proxy.size.width / 2,
                height: start.y - proxy.size.height / 2
            )
            ZStack {
                Color.black.opacity(
                    entered && !exited ? 0.74 : 0
                )

                RadialGradient(
                    colors: [
                        Color.white.opacity(0.12),
                        Color(hex: 0x63B9FF).opacity(0.14),
                        Color(hex: 0x7B6CFF).opacity(0.07),
                        Color.clear
                    ],
                    center: .top,
                    startRadius: 8,
                    endRadius: max(
                        proxy.size.width,
                        proxy.size.height
                    ) * 0.72
                )
                .opacity(entered && !exited ? 1 : 0)

                DanmakuMarqueeField(
                    text: playback.text.isEmpty
                        ? sendEffectCopy(
                            "短信",
                            "Messages",
                            "Сообщения"
                        )
                        : playback.text,
                    animated: animated
                )
                .frame(
                    width: proxy.size.width,
                    height: proxy.size.height
                )
                .opacity(entered && !exited ? 1 : 0)
                .mask {
                    LinearGradient(
                        stops: [
                            .init(
                                color: Color.white.opacity(0.32),
                                location: 0
                            ),
                            .init(color: .white, location: 0.12),
                            .init(color: .white, location: 0.88),
                            .init(
                                color: Color.white.opacity(0.36),
                                location: 1
                            )
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .scaleEffect(exited ? 1.10 : (entered ? 1 : 0.16))
                .offset(
                    x: entered ? 0 : startOffset.width,
                    y: entered ? 0 : startOffset.height
                )
                .blur(radius: exited ? 8 : (entered ? 0 : 12))

                LinearGradient(
                    colors: [
                        Color.black.opacity(0.26),
                        Color.clear,
                        Color(hex: 0x266BFF).opacity(0.05),
                        Color.black.opacity(0.30)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .opacity(entered && !exited ? 1 : 0)

                HStack(spacing: 7) {
                    Capsule()
                        .fill(Color.white.opacity(0.76))
                        .frame(width: 26, height: 2)
                    Circle()
                        .fill(Color(hex: 0x8BD8FF))
                        .frame(width: 4, height: 4)
                    Capsule()
                        .fill(Color.white.opacity(0.34))
                        .frame(width: 16, height: 2)
                }
                .shadow(
                    color: Color(hex: 0x69BFFF).opacity(0.78),
                    radius: 12
                )
                .opacity(entered && !exited ? 0.72 : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
        }
    }
}

private struct DanmakuMarqueeField: UIViewRepresentable {
    let text: String
    let animated: Bool

    func makeUIView(context: Context) -> DanmakuMarqueeView {
        let view = DanmakuMarqueeView()
        view.configure(text: text, animated: animated)
        return view
    }

    func updateUIView(
        _ uiView: DanmakuMarqueeView,
        context: Context
    ) {
        uiView.configure(text: text, animated: animated)
    }
}

private final class DanmakuMarqueeView: UIView {
    private var displayText = ""
    private var animated = true
    private var renderedSize = CGSize.zero
    private var configuredSignature = ""
    private var rowLayers: [CALayer] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        isUserInteractionEnabled = false
        layer.masksToBounds = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(text: String, animated: Bool) {
        let compact = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let value = compact.isEmpty
            ? sendEffectCopy(
                "短信",
                "Messages",
                "Сообщения"
            )
            : compact
        let signature = value + "|" + (animated ? "1" : "0")
        guard signature != configuredSignature else { return }
        configuredSignature = signature
        displayText = value
        self.animated = animated
        renderedSize = .zero
        if bounds.width > 1, bounds.height > 1 {
            rebuildRows()
        } else {
            setNeedsLayout()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.width > 1, bounds.height > 1 else { return }
        guard abs(renderedSize.width - bounds.width) > 0.5
            || abs(renderedSize.height - bounds.height) > 0.5 else {
            return
        }
        rebuildRows()
    }

    private func rebuildRows() {
        rowLayers.forEach {
            $0.removeAllAnimations()
            $0.removeFromSuperlayer()
        }
        rowLayers.removeAll()
        guard bounds.width > 1, bounds.height > 1, !displayText.isEmpty else {
            return
        }
        renderedSize = bounds.size

        let rowCount = max(
            11,
            min(22, Int(ceil(bounds.height / 46)))
        )
        let rowHeight = bounds.height / CGFloat(rowCount)
        let baseText = String(displayText.prefix(20))
        let weights: [UIFont.Weight] = [
            .medium,
            .semibold,
            .regular,
            .bold,
            .heavy
        ]
        let tints: [UIColor] = [
            UIColor.white,
            UIColor(hex: 0xC7E9FF),
            UIColor.white,
            UIColor(hex: 0xD7CEFF),
            UIColor(hex: 0xFFE5BE)
        ]
        let centerRow = CGFloat(rowCount - 1) / 2

        for index in 0..<rowCount {
            let seed = CGFloat((index * 37 + 11) % 100) / 100
            let centerDistance = abs(CGFloat(index) - centerRow)
                / max(1, centerRow)
            let fontSize = min(
                31,
                max(
                    15,
                    rowHeight
                        * (focusedRow(index) ? 0.62 : 0.49)
                )
            )
            let weight = weights[(index * 3 + rowCount) % weights.count]
            let font = UIFont.systemFont(ofSize: fontSize, weight: weight)
            let alpha = 0.34
                + (1 - centerDistance) * 0.34
                + (index.isMultiple(of: 5) ? 0.16 : 0)
            let color = tints[(index * 2 + rowCount) % tints.count]
                .withAlphaComponent(min(0.90, alpha))
            let glowColor = index.isMultiple(of: 3)
                ? UIColor(hex: 0x69C9FF)
                : UIColor(hex: 0x907DFF)
            let shadow = NSShadow()
            shadow.shadowColor = glowColor.withAlphaComponent(0.52)
            shadow.shadowBlurRadius = 5
            shadow.shadowOffset = CGSize(width: 0, height: 1)
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .left
            paragraph.lineBreakMode = .byClipping
            let attributes: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: color,
                .paragraphStyle: paragraph,
                .shadow: shadow
            ]
            let attributed = NSAttributedString(
                string: baseText,
                attributes: attributes
            )
            let measured = attributed.size()
            let imageSize = CGSize(
                width: ceil(measured.width) + 4,
                height: ceil(rowHeight)
            )
            let format = UIGraphicsImageRendererFormat.default()
            format.opaque = false
            format.scale = min(UIScreen.main.scale, 2)
            let image = UIGraphicsImageRenderer(
                size: imageSize,
                format: format
            ).image { _ in
                attributed.draw(
                    at: CGPoint(
                        x: 1,
                        y: max(0, (rowHeight - measured.height) / 2)
                    )
                )
            }
            guard let cgImage = image.cgImage else { continue }

            let gap = max(24, fontSize * 1.35)
            let unitWidth = imageSize.width + gap
            let copiesPerStrip = max(
                2,
                Int(ceil(bounds.width * 1.58 / unitWidth)) + 1
            )
            let stripWidth = unitWidth * CGFloat(copiesPerStrip)
            let track = CALayer()
            let y = CGFloat(index) * rowHeight - 1
            track.backgroundColor = UIColor.clear.cgColor
            track.masksToBounds = false
            track.zPosition = focusedRow(index) ? 4 : 1
            let leftward = index.isMultiple(of: 2)
            track.frame = CGRect(
                x: 0,
                y: y,
                width: stripWidth * 2,
                height: rowHeight + 2
            )
            for copyIndex in 0..<(copiesPerStrip * 2) {
                let copy = CALayer()
                copy.contents = cgImage
                copy.contentsGravity = .resizeAspect
                copy.contentsScale = format.scale
                copy.frame = CGRect(
                    x: CGFloat(copyIndex) * unitWidth,
                    y: 0,
                    width: imageSize.width,
                    height: imageSize.height
                )
                track.addSublayer(copy)
            }

            if animated {
                let speed = 96 + seed * 64
                let duration = CFTimeInterval(stripWidth / speed)
                let move = CABasicAnimation(
                    keyPath: "transform.translation.x"
                )
                if leftward {
                    move.fromValue = 0
                    move.toValue = -stripWidth
                    track.frame.origin.x = -stripWidth
                } else {
                    move.fromValue = -stripWidth
                    move.toValue = 0
                    track.frame.origin.x = 0
                }
                move.duration = max(5.4, duration)
                move.timingFunction = CAMediaTimingFunction(name: .linear)
                move.repeatCount = .infinity
                move.isRemovedOnCompletion = false
                track.add(move, forKey: "danmaku.marquee")
            } else {
                track.frame.origin.x = leftward ? 0 : -stripWidth
            }
            layer.addSublayer(track)
            rowLayers.append(track)
        }
    }

    private func focusedRow(_ index: Int) -> Bool {
        index.isMultiple(of: 4) || index == 2
    }
}

struct BubbleSendEffectPlayback: Equatable {
    let id: UUID
    let effect: BubbleSendEffect
    let frame: CGRect?
    let text: String
}

private struct BubbleEffectPose {
    var scale: CGFloat = 1
    var offsetX: CGFloat = 0
    var offsetY: CGFloat = 0
    var rotation: Double = 0
    var opacity: Double = 1
    var blur: CGFloat = 0
}

struct BubbleSendEffectOverlay: View {
    let playback: BubbleSendEffectPlayback
    let preview: Bool
    let onFinished: (UUID) -> Void

    @State private var primed = false
    @State private var started = false
    @State private var startDate = Date()

    init(
        playback: BubbleSendEffectPlayback,
        preview: Bool = false,
        onFinished: @escaping (UUID) -> Void
    ) {
        self.playback = playback
        self.preview = preview
        self.onFinished = onFinished
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: false)) {
            timeline in
            GeometryReader { proxy in
                let elapsed = started
                    ? max(0, timeline.date.timeIntervalSince(startDate))
                    : 0
                let progress = CGFloat(
                    min(1, max(0, elapsed / playback.effect.duration))
                )
                let globalOrigin = proxy.frame(in: .global).origin
                let target = localBubbleFrame(
                    proxy: proxy,
                    globalOrigin: globalOrigin
                )
                let pose = bubblePose(progress)
                let reveal = bubbleReveal(progress)
                let motionScale: CGFloat = preview
                    ? min(1, max(0.38, proxy.size.height / 460))
                    : 1

                ZStack {
                    Color.black
                        .opacity(backdropOpacity(progress))
                        .ignoresSafeArea(
                            edges: preview ? Edge.Set() : .all
                        )

                    bubbleParticles(
                        frame: target,
                        progress: progress,
                        reveal: reveal
                    )
                    .frame(
                        width: proxy.size.width,
                        height: proxy.size.height
                    )

                    EffectMessageBubble(
                        text: playback.text,
                        fixedWidth: target.width,
                        fixedHeight: target.height
                    )
                    .frame(width: target.width, height: target.height)
                    .scaleEffect(pose.scale)
                    .rotationEffect(.degrees(pose.rotation))
                    .offset(
                        x: pose.offsetX * motionScale,
                        y: pose.offsetY * motionScale
                    )
                    .blur(radius: pose.blur)
                    .opacity(pose.opacity * (primed ? 1 : 0.82))
                    .shadow(
                        color: bubbleGlow(progress),
                        radius: bubbleGlowRadius(progress),
                        x: 0,
                        y: progress < 0.4 ? 10 : 4
                    )
                    .position(x: target.midX, y: target.midY)

                    if playback.effect == .invisibleInk {
                        invisibleInkLayer(
                            frame: target,
                            reveal: reveal
                        )
                        .frame(
                            width: proxy.size.width,
                            height: proxy.size.height
                        )
                    }
                }
                .frame(
                    width: proxy.size.width,
                    height: proxy.size.height
                )
            }
        }
        .ignoresSafeArea(edges: preview ? Edge.Set() : .all)
        .allowsHitTesting(false)
        .task(id: playback.id) {
            started = false
            primed = false
            startDate = Date()
            try? await Task.sleep(nanoseconds: 18_000_000)
            guard !Task.isCancelled else { return }
            started = true
            if !preview {
                triggerHaptic()
            }
            withAnimation(
                .spring(response: 0.34, dampingFraction: 0.74)
            ) {
                primed = true
            }
            if playback.effect == .slam && !preview {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    let rigid = UIImpactFeedbackGenerator(style: .rigid)
                    rigid.prepare()
                    rigid.impactOccurred(intensity: 0.92)
                }
            }
            let duration = UInt64(
                (playback.effect.duration + 0.06) * 1_000_000_000
            )
            try? await Task.sleep(nanoseconds: duration)
            guard !Task.isCancelled else { return }
            onFinished(playback.id)
        }
    }

    private func localBubbleFrame(
        proxy: GeometryProxy,
        globalOrigin: CGPoint
    ) -> CGRect {
        if let frame = playback.frame {
            let width = max(48, min(proxy.size.width - 24, frame.width))
            let height = max(38, min(proxy.size.height - 24, frame.height))
            let converted = frame.offsetBy(
                dx: -globalOrigin.x,
                dy: -globalOrigin.y
            )
            return CGRect(
                x: converted.midX - width / 2,
                y: converted.midY - height / 2,
                width: width,
                height: height
            )
        }
        if preview {
            let width = min(204, max(124, proxy.size.width - 54))
            let height: CGFloat = 58
            return CGRect(
                x: (proxy.size.width - width) / 2,
                y: proxy.size.height * 0.58 - height / 2,
                width: width,
                height: height
            )
        }
        let width = min(236, max(156, proxy.size.width - 92))
        return CGRect(
            x: proxy.size.width - width - 22,
            y: proxy.size.height - max(136, L.safeBottom + 112),
            width: width,
            height: 58
        )
    }

    private func triggerHaptic() {
        switch playback.effect {
        case .slam:
            let heavy = UIImpactFeedbackGenerator(style: .heavy)
            heavy.prepare()
            heavy.impactOccurred(intensity: 1)
        case .loud:
            let medium = UIImpactFeedbackGenerator(style: .medium)
            medium.prepare()
            medium.impactOccurred(intensity: 0.9)
        case .gentle:
            UISelectionFeedbackGenerator().selectionChanged()
        case .invisibleInk:
            SystemHaptics.soft()
        }
    }

    private func backdropOpacity(_ t: CGFloat) -> Double {
        switch playback.effect {
        case .slam:
            return 0.34 * pow(Double(max(0, 1 - t)), 1.35)
        case .loud:
            let pulse = sin(t * .pi) * 0.08
            return Double(0.10 * pulse + 0.14 * (1 - t))
        case .gentle:
            return Double(0.16 * (1 - t) * sin(t * .pi))
        case .invisibleInk:
            return Double(0.20 * (1 - t))
        }
    }

    private func bubbleGlow(_ t: CGFloat) -> Color {
        switch playback.effect {
        case .slam:
            return Color.white.opacity(Double(0.28 * (1 - t)))
        case .loud:
            return Color(uiColor: .systemBlue)
                .opacity(Double(0.48 * (1 - t)))
        case .gentle:
            return Color(hex: 0xA8D8FF)
                .opacity(Double(0.34 * sin(t * .pi)))
        case .invisibleInk:
            return Color(hex: 0x8FB9E8)
                .opacity(Double(0.16 * (1 - t)))
        }
    }

    private func bubbleGlowRadius(_ t: CGFloat) -> CGFloat {
        switch playback.effect {
        case .slam:
            return t < 0.34 ? 8 : 20 * (1 - t) + 8
        case .loud:
            return 22 * (0.4 + sin(t * .pi * 5) * 0.12 + (1 - t) * 0.30)
        case .gentle:
            return 18
        case .invisibleInk:
            return 12
        }
    }

    private func bubbleReveal(_ t: CGFloat) -> CGFloat {
        guard playback.effect == .invisibleInk else { return 1 }
        let p = clamp((t - 0.22) / 0.48)
        return p * p * (3 - 2 * p)
    }

    private func bubblePose(_ t: CGFloat) -> BubbleEffectPose {
        switch playback.effect {
        case .slam:
            if t < 0.30 {
                let p = clamp(t / 0.30)
                let fall = p * p
                return BubbleEffectPose(
                    scale: 1.48 - 0.48 * p,
                    offsetX: 0,
                    offsetY: -250 * (1 - fall),
                    rotation: Double((1 - p) * 3.5),
                    opacity: min(1, p * 2.4),
                    blur: 0
                )
            }
            if t < 0.48 {
                let p = clamp((t - 0.30) / 0.18)
                let impact = sin(p * .pi)
                return BubbleEffectPose(
                    scale: 1 - impact * 0.105,
                    offsetX: sin(p * .pi * 5) * 6 * (1 - p),
                    offsetY: impact * 4,
                    rotation: 0,
                    opacity: 1,
                    blur: 0
                )
            }
            let p = clamp((t - 0.48) / 0.52)
            let settle = sin(p * .pi * 3) * (1 - p)
            return BubbleEffectPose(
                scale: 1 + settle * 0.045,
                offsetX: 0,
                offsetY: -settle * 5,
                rotation: 0,
                opacity: 1,
                blur: 0
            )

        case .loud:
            let scale = keyframes(
                t,
                times: [0, 0.10, 0.27, 0.40, 0.55, 0.69, 0.84, 1],
                values: [0.86, 1.38, 1.03, 1.54, 1.09, 1.43, 1.02, 1]
            )
            let ring = sin(t * .pi * 8) * (1 - t)
            return BubbleEffectPose(
                scale: scale,
                offsetX: ring * 2.2,
                offsetY: -sin(t * .pi) * 8,
                rotation: Double(ring * 0.55),
                opacity: min(1, 0.24 + t * 8),
                blur: 0
            )

        case .gentle:
            let p = sin(t * .pi)
            return BubbleEffectPose(
                scale: 1 + p * 0.085,
                offsetX: sin(t * .pi * 1.8) * 5 * p,
                offsetY: -p * 46,
                rotation: Double(-sin(t * .pi * 1.35) * 3.1 * p),
                opacity: 1,
                blur: 0
            )

        case .invisibleInk:
            let reveal = bubbleReveal(t)
            return BubbleEffectPose(
                scale: 1 + sin(t * .pi) * 0.015,
                offsetX: 0,
                offsetY: 0,
                rotation: 0,
                opacity: min(1, 0.06 + reveal * 0.94),
                blur: (1 - reveal) * 16
            )
        }
    }

    @ViewBuilder
    private func bubbleParticles(
        frame: CGRect,
        progress: CGFloat,
        reveal: CGFloat
    ) -> some View {
        Canvas { context, _ in
            switch playback.effect {
            case .slam:
                drawSlamParticles(
                    &context,
                    frame: frame,
                    progress: progress
                )
            case .loud:
                drawLoudParticles(
                    &context,
                    frame: frame,
                    progress: progress
                )
            case .gentle:
                drawGentleParticles(
                    &context,
                    frame: frame,
                    progress: progress
                )
            case .invisibleInk:
                drawInvisibleInkParticles(
                    &context,
                    frame: frame,
                    reveal: reveal
                )
            }
        }
    }

    private func drawSlamParticles(
        _ context: inout GraphicsContext,
        frame: CGRect,
        progress: CGFloat
    ) {
        guard progress >= 0.29 else { return }
        let center = CGPoint(x: frame.midX, y: frame.midY)
        let p = clamp((progress - 0.29) / 0.48)
        let fade = 1 - p
        let inset = -18 - p * 96
        let ring = frame.insetBy(dx: inset, dy: inset)
        let whiteOpacity = Double(0.62 * fade)
        let blueOpacity = Double(0.58 * fade)
        context.stroke(
            Path(ellipseIn: ring),
            with: .color(Color.white.opacity(whiteOpacity)),
            lineWidth: 3.2 - p * 1.7
        )
        context.stroke(
            Path(ellipseIn: ring.insetBy(dx: 9, dy: 9)),
            with: .color(
                Color(uiColor: .systemBlue).opacity(blueOpacity)
            ),
            lineWidth: 2.0
        )
        for index in 0..<16 {
            let angle = CGFloat(index) * .pi * 2 / 16 + 0.12
            let inner = 1 + p * 0.26
            let outer = inner + 0.16 + p * 0.34
            let startX = center.x + cos(angle) * frame.width * 0.42 * inner
            let startY = center.y + sin(angle) * frame.height * 0.70 * inner
            let endX = center.x + cos(angle) * frame.width * 0.42 * outer
            let endY = center.y + sin(angle) * frame.height * 0.70 * outer
            var line = Path()
            line.move(to: CGPoint(x: startX, y: startY))
            line.addLine(to: CGPoint(x: endX, y: endY))
            context.stroke(
                line,
                with: .color(
                    Color(hex: 0xB7E4FF)
                        .opacity(Double(0.68 * fade))
                ),
                lineWidth: 1.8
            )
        }
    }

    private func drawLoudParticles(
        _ context: inout GraphicsContext,
        frame: CGRect,
        progress: CGFloat
    ) {
        for index in 0..<4 {
            let phase = CGFloat(index) * 0.23
            let p = (progress * 1.65 + phase)
                .truncatingRemainder(dividingBy: 1)
            let fade = CGFloat(pow(Double(max(0, 1 - p)), 1.35))
            let spread = 14 + p * 82
            let ring = frame.insetBy(dx: -spread, dy: -spread)
            let blueOpacity = Double(0.52 * fade)
            let whiteOpacity = Double(0.28 * fade)
            context.stroke(
                Path(ellipseIn: ring),
                with: .color(
                    Color(uiColor: .systemBlue).opacity(blueOpacity)
                ),
                lineWidth: 3.0 - p * 1.5
            )
            context.stroke(
                Path(ellipseIn: ring.insetBy(dx: 5, dy: 5)),
                with: .color(Color.white.opacity(whiteOpacity)),
                lineWidth: 1.2
            )
        }
    }

    private func drawGentleParticles(
        _ context: inout GraphicsContext,
        frame: CGRect,
        progress: CGFloat
    ) {
        let center = CGPoint(x: frame.midX, y: frame.midY)
        let glowOpacity = Double(0.22 * sin(progress * .pi))
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 14))
            layer.fill(
                Path(
                    ellipseIn: frame.insetBy(dx: -22, dy: -18)
                ),
                with: .color(
                    Color(hex: 0x9BD4FF).opacity(glowOpacity)
                )
            )
        }
        for index in 0..<14 {
            let seed = CGFloat(index)
            let phase = seed * 0.083
            let p = (progress * 0.94 + phase)
                .truncatingRemainder(dividingBy: 1)
            let drift = sin(seed * 2.37 + p * 3.1)
            let x = center.x + drift * frame.width * 0.62
            let y = frame.maxY + 16 - p * (frame.height + 126)
            let side = 2.4 + CGFloat(index % 3) * 1.1
            let alpha = Double(sin(p * .pi) * 0.64)
            let dot = CGRect(
                x: x - side / 2,
                y: y - side / 2,
                width: side,
                height: side
            )
            let dotColor = index.isMultiple(of: 3)
                ? Color.white
                : Color(hex: 0xA9DBFF)
            context.fill(
                Path(ellipseIn: dot),
                with: .color(dotColor.opacity(alpha))
            )
        }
    }

    private func drawInvisibleInkParticles(
        _ context: inout GraphicsContext,
        frame: CGRect,
        reveal: CGFloat
    ) {
        let center = CGPoint(x: frame.midX, y: frame.midY)
        let drift = 1 - reveal
        for index in 0..<18 {
            let seed = CGFloat(index)
            let angle = seed * 1.83
            let radius = frame.width
                * (0.12 + CGFloat(index % 5) * 0.085)
            let x = center.x
                + cos(angle) * radius * (0.72 + drift * 0.52)
            let y = center.y
                + sin(angle) * radius * 0.48 * (0.72 + drift * 0.36)
            let size = 5 + CGFloat(index % 4) * 2.4
            let rect = CGRect(
                x: x - size / 2,
                y: y - size / 2,
                width: size,
                height: size
            )
            context.fill(
                Path(ellipseIn: rect),
                with: .color(
                    Color(hex: 0xD5E4F5)
                        .opacity(Double(0.70 * drift))
                )
            )
        }
    }

    private func invisibleInkLayer(
        frame: CGRect,
        reveal: CGFloat
    ) -> some View {
        let strength = 1 - reveal
        return Canvas { context, _ in
            let expanded = frame.insetBy(dx: -10, dy: -10)
            context.clip(
                to: Path(
                    roundedRect: expanded,
                    cornerRadius: 28
                )
            )
            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 11))
                for index in 0..<28 {
                    let seed = CGFloat(index)
                    let x = expanded.minX
                        + expanded.width
                        * (
                            0.08
                                + CGFloat((index * 37) % 89) / 100
                        )
                        + sin(seed * 1.7 + reveal * 7) * 9
                    let y = expanded.minY
                        + expanded.height
                        * (
                            0.08
                                + CGFloat((index * 53) % 84) / 100
                        )
                        + cos(seed * 1.3 + reveal * 6) * 7
                    let w = 34 + CGFloat(index % 5) * 13
                    let h = 24 + CGFloat(index % 4) * 10
                    layer.fill(
                        Path(
                            ellipseIn: CGRect(
                                x: x - w / 2,
                                y: y - h / 2,
                                width: w,
                                height: h
                            )
                        ),
                        with: .color(
                            Color.dyn(0x263441, 0xC1D0DE)
                                .opacity(
                                    (0.24 + CGFloat(index % 3) * 0.08)
                                        * strength
                                )
                        )
                    )
                }
            }
            for index in 0..<16 {
                let seed = CGFloat(index)
                let x = expanded.minX
                    + expanded.width
                    * (
                        0.10
                            + CGFloat((index * 43) % 83) / 100
                    )
                let y = expanded.minY
                    + expanded.height
                    * (
                        0.10
                            + CGFloat((index * 67) % 80) / 100
                    )
                    let side = 1.8 + CGFloat(index % 3) * 0.7
                context.fill(
                    Path(
                        ellipseIn: CGRect(
                            x: x - side / 2,
                            y: y - side / 2,
                            width: side,
                            height: side
                        )
                    ),
                    with: .color(
                        Color.white.opacity(
                            0.82 * strength * (0.55 + sin(seed) * 0.25)
                        )
                    )
                )
            }
        }
    }

    private func clamp(_ value: CGFloat) -> CGFloat {
        min(1, max(0, value))
    }

    private func keyframes(
        _ value: CGFloat,
        times: [CGFloat],
        values: [CGFloat]
    ) -> CGFloat {
        guard let first = values.first, values.count == times.count else {
            return value
        }
        if value <= times[0] { return first }
        if let lastTime = times.last,
           let lastValue = values.last,
           value >= lastTime {
            return lastValue
        }
        for index in 1..<times.count where value <= times[index] {
            let span = max(0.0001, times[index] - times[index - 1])
            let p = (value - times[index - 1]) / span
            let eased = p * p * (3 - 2 * p)
            return values[index - 1]
                + (values[index] - values[index - 1]) * eased
        }
        return values.last ?? first
    }
}

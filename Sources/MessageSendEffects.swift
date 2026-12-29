import SwiftUI
import UIKit

private func sendEffectCopy(
    _ zh: String,
    _ en: String,
    _ ru: String
) -> String {
    if Lang.isEnglish { return en }
    if Lang.isRussian { return ru }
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
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard !pressed else { return }
                    pressed = true
                    longPressed = false
                    pressGeneration &+= 1
                    let token = pressGeneration
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                        guard self.pressed,
                              self.pressGeneration == token else { return }
                        self.longPressed = true
                        UIImpactFeedbackGenerator(style: .medium)
                            .impactOccurred(intensity: 0.80)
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
    @State private var previewPhase = false

    private var options: [MessageSendEffectSelection] {
        switch tab {
        case .screen:
            return [.none, .fullscreenText]
                + StickerFullscreenEffect.messageEffectChoices.map {
                    .screen($0)
                }
        case .bubble:
            return [.none] + BubbleSendEffect.allCases.map {
                .bubble($0)
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.30)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture(perform: onCancel)

            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    Text(sendEffectCopy(
                        "发送效果",
                        "Send with Effect",
                        "Эффект отправки"
                    ))
                    .font(systemTextFont(20, .semibold, relativeTo: .title3))
                    .tracking(-0.02)
                    .foregroundStyle(C.label)
                    Spacer(minLength: 0)
                    Button(action: onCancel) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(C.label)
                            .frame(width: 34, height: 34)
                            .background(
                                Circle().fill(Color.primary.opacity(0.07))
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Tr("关闭"))
                }

                previewCard

                HStack(spacing: 4) {
                    ForEach(MessageSendEffectTab.allCases) { item in
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            tab = item
                            selection = .none
                        } label: {
                            Text(item.title)
                                .font(systemTextFont(
                                    14,
                                    tab == item ? .semibold : .medium,
                                    relativeTo: .subheadline
                                ))
                                .foregroundStyle(
                                    tab == item ? C.label : C.subLabel
                                )
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(
                                    Capsule().fill(
                                        tab == item
                                            ? Color.dyn(0xFFFFFF, 0x2E2E32)
                                            : Color.clear
                                    )
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(4)
                .background(
                    Capsule().fill(Color.primary.opacity(0.055))
                )

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(Array(options.enumerated()), id: \.offset) {
                            _, option in
                            effectChip(option)
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.vertical, 2)
                }

                Button(action: onSend) {
                    Text(sendEffectCopy("发送", "Send", "Отправить"))
                        .font(systemTextFont(
                            17,
                            .semibold,
                            relativeTo: .headline
                        ))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            Capsule().fill(Color(uiColor: .systemBlue))
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(sendEffectCopy(
                    "发送",
                    "Send",
                    "Отправить"
                ))
            }
            .padding(16)
            .background {
                let shape = RoundedRectangle(
                    cornerRadius: 30,
                    style: .continuous
                )
                ZStack {
                    NativeUltraThinFrostedSurface(
                        shape: AnyShape(shape),
                        showsEdge: true
                    )
                    shape.fill(
                        Color.dyn(0xF9F9FC, 0x1B1B1E).opacity(0.88)
                    )
                }
            }
            .clipShape(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(C.hairline.opacity(0.72), lineWidth: 0.6)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, max(14, L.safeBottom + 8))
        }
        .transition(.opacity.combined(with: .move(edge: .bottom)))
        .zIndex(8)
    }

    private var previewCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.dyn(0xEFF2F8, 0x101012).opacity(0.96))

            if selection == .fullscreenText {
                Text(previewText.isEmpty
                     ? sendEffectCopy(
                        "今晚一起看烟花",
                        "Watch the fireworks tonight",
                        "Давай посмотрим фейерверк"
                     )
                     : previewText)
                    .font(systemTextFont(
                        28,
                        .bold,
                        relativeTo: .title1
                    ))
                    .tracking(-0.03)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.48)
                    .padding(.horizontal, 24)
            } else if selection.isNone {
                Text(previewText.isEmpty
                     ? sendEffectCopy(
                        "输入文字后选择发送效果",
                        "Type a message, then choose an effect",
                        "Введите сообщение и выберите эффект"
                     )
                     : previewText)
                    .font(systemTextFont(
                        16,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .padding(.horizontal, 24)
            } else {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color(uiColor: .systemBlue).opacity(0.24),
                                        Color.clear
                                    ],
                                    center: .center,
                                    startRadius: 2,
                                    endRadius: 72
                                )
                            )
                            .frame(width: 136, height: 136)
                            .scaleEffect(previewPhase ? 1.14 : 0.72)

                        ForEach(0..<3, id: \.self) { index in
                            Image(systemName: selection.symbol)
                                .font(.system(
                                    size: 31 + CGFloat(index) * 5,
                                    weight: .semibold
                                ))
                                .foregroundStyle(
                                    Color(uiColor: .systemBlue)
                                        .opacity(0.46 - CGFloat(index) * 0.13)
                                )
                                .scaleEffect(
                                    previewPhase
                                        ? 1.12 + CGFloat(index) * 0.18
                                        : 0.62 + CGFloat(index) * 0.06
                                )
                                .opacity(previewPhase ? 0.58 : 0.22)
                        }

                        if case .bubble = selection {
                            RoundedRectangle(
                                cornerRadius: 22,
                                style: .continuous
                            )
                            .fill(Color(uiColor: .systemBlue))
                            .frame(width: 148, height: 50)
                            .overlay {
                                Text(previewText.isEmpty
                                     ? selection.title
                                     : previewText)
                                    .font(systemTextFont(
                                        14,
                                        .semibold,
                                        relativeTo: .subheadline
                                    ))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .padding(.horizontal, 14)
                            }
                            .shadow(
                                color: Color(uiColor: .systemBlue).opacity(0.42),
                                radius: previewPhase ? 22 : 7,
                                y: previewPhase ? 10 : 3
                            )
                            .scaleEffect(
                                previewPhase
                                    ? (selection == .bubble(.loud) ? 1.12 : 1.04)
                                    : 0.82
                            )
                            .rotationEffect(
                                .degrees(
                                    previewPhase
                                        ? (selection == .bubble(.slam) ? -3 : 0)
                                        : 0
                                )
                            )
                        } else {
                            Image(systemName: selection.symbol)
                                .font(.system(size: 52, weight: .bold))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(Color(uiColor: .systemBlue))
                                .scaleEffect(previewPhase ? 1.16 : 0.78)
                                .rotationEffect(
                                    .degrees(previewPhase ? 7 : -7)
                                )
                                .shadow(
                                    color: Color(uiColor: .systemBlue)
                                        .opacity(previewPhase ? 0.62 : 0.20),
                                    radius: previewPhase ? 24 : 6
                                )
                        }
                    }
                    .frame(height: 108)
                    Text(selection.title)
                        .font(systemTextFont(
                            13,
                            .semibold,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.subLabel)
                }
            }
        }
        .frame(height: 148)
        .clipShape(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(C.hairline.opacity(0.48), lineWidth: 0.55)
        }
        .task(id: selection) {
            previewPhase = false
            try? await Task.sleep(nanoseconds: 24_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(
                .easeInOut(duration: 0.78)
                    .repeatForever(autoreverses: true)
            ) {
                previewPhase = true
            }
        }
    }

    private func effectChip(
        _ option: MessageSendEffectSelection
    ) -> some View {
        let selected = option == selection
        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            selection = option
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(
                            selected
                                ? Color(uiColor: .systemBlue).opacity(0.16)
                                : Color.primary.opacity(0.055)
                        )
                    Image(systemName: option.symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(
                            selected
                                ? Color(uiColor: .systemBlue)
                                : C.label
                        )
                }
                .frame(width: 46, height: 46)
                .overlay {
                    Circle()
                        .stroke(
                            selected
                                ? Color(uiColor: .systemBlue).opacity(0.38)
                                : Color.clear,
                            lineWidth: 1
                        )
                }

                Text(option.title)
                    .font(systemTextFont(
                        11.5,
                        selected ? .semibold : .medium,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(selected ? C.label : C.subLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .frame(width: 76)
            }
            .frame(width: 76)
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct FullscreenTextEffectPlayback: Equatable {
    let id: UUID
    let text: String
}

struct FullscreenTextEffectOverlay: View {
    let playback: FullscreenTextEffectPlayback
    let onFinished: (UUID) -> Void

    @State private var entered = false
    @State private var exited = false

    var body: some View {
        GeometryReader { proxy in
            let fontSize = min(
                58,
                max(38, proxy.size.width * 0.132)
            )
            ZStack {
                Color.black.opacity(
                    entered && !exited ? 0.74 : 0
                )
                    .ignoresSafeArea()

                RadialGradient(
                    colors: [
                        Color.white.opacity(0.19),
                        Color(hex: 0x67BFFF).opacity(0.15),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 8,
                    endRadius: max(
                        proxy.size.width,
                        proxy.size.height
                    ) * 0.56
                )
                .opacity(entered && !exited ? 1 : 0)

                ForEach(0..<20, id: \.self) { index in
                    let angle = CGFloat(index) * 2.399
                    let radius = CGFloat(72 + (index % 6) * 42)
                    Circle()
                        .fill(
                            index.isMultiple(of: 3)
                                ? Color.white
                                : Color(hex: 0x8FD8FF)
                        )
                        .frame(
                            width: index.isMultiple(of: 2) ? 6 : 4,
                            height: index.isMultiple(of: 2) ? 6 : 4
                        )
                        .shadow(
                            color: Color(hex: 0x71C8FF).opacity(0.88),
                            radius: 7
                        )
                        .offset(
                            x: cos(angle) * radius * (entered ? 1 : 0.24),
                            y: sin(angle) * radius * (entered ? 1 : 0.24)
                        )
                        .scaleEffect(
                            entered && !exited
                                ? 0.75 + CGFloat(index % 4) * 0.18
                                : 0.25
                        )
                        .opacity(entered && !exited ? 0.86 : 0)
                }

                Text(playback.text.isEmpty
                     ? sendEffectCopy(
                        "星光",
                        "Starlight",
                        "Звёздный свет"
                     )
                     : playback.text)
                    .font(.system(
                        size: fontSize,
                        weight: .black,
                        design: .rounded
                    ))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.46)
                    .foregroundStyle(.white)
                    .shadow(
                        color: Color(hex: 0x6CC8FF).opacity(0.78),
                        radius: 24
                    )
                    .shadow(
                        color: Color.black.opacity(0.48),
                        radius: 3,
                        y: 2
                    )
                    .scaleEffect(exited ? 1.16 : (entered ? 1 : 0.42))
                    .rotation3DEffect(
                        .degrees(exited ? 7 : (entered ? 0 : -22)),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.55
                    )
                    .opacity(
                        exited ? 0 : (entered ? 1 : 0.12)
                    )
                    .blur(
                        radius: exited ? 12 : (entered ? 0 : 22)
                    )
                    .padding(.horizontal, 22)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .allowsHitTesting(false)
        .task(id: playback.id) {
            withAnimation(
                .interactiveSpring(
                    response: 0.46,
                    dampingFraction: 0.68,
                    blendDuration: 0.04
                )
            ) {
                entered = true
            }
            do {
                try await Task.sleep(nanoseconds: 1_620_000_000)
            } catch {
                return
            }
            withAnimation(.easeOut(duration: 0.38)) {
                exited = true
            }
            try? await Task.sleep(nanoseconds: 440_000_000)
            guard !Task.isCancelled else { return }
            onFinished(playback.id)
        }
    }
}

struct BubbleSendEffectPlayback: Equatable {
    let id: UUID
    let effect: BubbleSendEffect
    let origin: CGPoint?
}

struct BubbleSendEffectOverlay: View {
    let playback: BubbleSendEffectPlayback
    let onFinished: (UUID) -> Void

    @State private var progress: CGFloat = 0
    @State private var primed = false

    var body: some View {
        GeometryReader { proxy in
            let origin = playback.origin ?? CGPoint(
                x: proxy.size.width - 54,
                y: proxy.size.height - 112
            )
            ZStack {
                fullScreenBackdrop
                    .frame(
                        width: proxy.size.width,
                        height: proxy.size.height
                    )
                effectMarks
                    .position(origin)
            }
            .frame(
                width: proxy.size.width,
                height: proxy.size.height
            )
        }
        .allowsHitTesting(false)
        .task(id: playback.id) {
            progress = 0
            primed = false
            switch playback.effect {
            case .slam:
                let heavy = UIImpactFeedbackGenerator(style: .heavy)
                heavy.prepare()
                heavy.impactOccurred(intensity: 1)
            case .loud:
                UIImpactFeedbackGenerator(style: .medium)
                    .impactOccurred(intensity: 0.9)
            case .gentle:
                UISelectionFeedbackGenerator().selectionChanged()
            case .invisibleInk:
                SystemHaptics.soft()
            }
            withAnimation(.easeIn(duration: 0.14)) {
                primed = true
            }
            try? await Task.sleep(nanoseconds: 140_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(
                .spring(
                    response: 0.48,
                    dampingFraction: 0.64,
                    blendDuration: 0.03
                )
            ) {
                progress = 1
            }
            if playback.effect == .slam {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                    UIImpactFeedbackGenerator(style: .rigid)
                        .impactOccurred(intensity: 0.82)
                }
            }
            try? await Task.sleep(nanoseconds: 1_120_000_000)
            guard !Task.isCancelled else { return }
            onFinished(playback.id)
        }
    }

    @ViewBuilder
    private var fullScreenBackdrop: some View {
        switch playback.effect {
        case .slam:
            Color.black.opacity(max(0, 0.12 * (1 - progress)))
        case .loud:
            Color.white.opacity(max(0, 0.055 * (1 - progress)))
        case .gentle, .invisibleInk:
            Color.clear
        }
    }

    @ViewBuilder
    private var effectMarks: some View {
        switch playback.effect {
        case .slam:
            ZStack {
                ForEach(0..<4, id: \.self) { index in
                    Circle()
                        .stroke(
                            Color(uiColor: .systemBlue)
                                .opacity(0.74 * (1 - progress)),
                            lineWidth: 2.8
                        )
                        .frame(width: 132, height: 132)
                        .scaleEffect(
                            primed
                                ? 0.34 + progress * (1.40 + CGFloat(index) * 0.24)
                                : 2.15
                        )
                        .blur(radius: progress * 0.7)
                }
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .fill(Color(uiColor: .systemBlue))
                    .frame(width: 104, height: 50)
                    .overlay {
                        Image(systemName: "arrow.down")
                            .font(.system(size: 25, weight: .black))
                            .foregroundStyle(.white)
                    }
                    .shadow(
                        color: Color(uiColor: .systemBlue).opacity(0.62),
                        radius: primed ? 20 : 6
                    )
                    .scaleEffect(primed ? 0.82 + progress * 0.18 : 1.72)
                    .rotationEffect(.degrees(primed ? 0 : -8))
                    .opacity(1 - max(0, progress - 0.74) / 0.26)
                Circle()
                    .fill(Color.white.opacity(0.82 * (1 - progress)))
                    .frame(width: 56, height: 56)
                    .scaleEffect(primed ? 0.55 + progress * 1.6 : 0.28)
            }

        case .loud:
            ZStack {
                ForEach(0..<5, id: \.self) { index in
                    Circle()
                        .stroke(
                            Color(uiColor: .systemBlue)
                                .opacity(
                                    (0.74 - CGFloat(index) * 0.095)
                                        * (1 - progress)
                                ),
                            lineWidth: 2.8
                        )
                        .frame(width: 132, height: 132)
                        .scaleEffect(
                            primed
                                ? 0.34 + progress * (1.25 + CGFloat(index) * 0.42)
                                : 0.24
                        )
                }
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 34, weight: .black))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color(uiColor: .systemBlue))
                    .frame(width: 82, height: 82)
                    .background(
                        Circle().fill(Color(uiColor: .systemBlue).opacity(0.14))
                    )
                    .scaleEffect(primed ? 1.0 + progress * 0.16 : 0.62)
                    .opacity(1 - max(0, progress - 0.84) / 0.16)
            }

        case .gentle:
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                Color.white.opacity(0.52),
                                Color(uiColor: .systemBlue).opacity(0.20),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 4,
                            endRadius: 105
                        )
                    )
                    .frame(width: 212, height: 212)
                    .scaleEffect(0.72 + progress * 0.34)
                    .opacity(0.86 * (1 - progress))
                ForEach(0..<12, id: \.self) { index in
                    let angle = CGFloat(index) * .pi * 2 / 12 + 0.3
                    let travel = CGFloat(42 + (index % 4) * 15)
                    Image(systemName: index.isMultiple(of: 2)
                          ? "sparkle"
                          : "heart.fill")
                        .font(.system(size: index.isMultiple(of: 2) ? 15 : 12))
                        .foregroundStyle(
                            (index.isMultiple(of: 2)
                                ? Color.white
                                : Color(hex: 0xFF6B9E))
                                .opacity(0.86 * (1 - progress))
                        )
                        .offset(
                            x: cos(angle) * travel * progress,
                            y: sin(angle) * travel * progress
                                - progress * 34
                        )
                        .scaleEffect(primed ? 0.82 + progress * 0.48 : 0.28)
                }
            }

        case .invisibleInk:
            ZStack {
                ForEach(0..<11, id: \.self) { index in
                    let angle = CGFloat(index) * 1.72
                    let radius = CGFloat(18 + (index % 4) * 12)
                    Capsule()
                        .fill(
                            Color.dyn(0x526070, 0xB9C9DA)
                                .opacity((0.50 - CGFloat(index % 3) * 0.08)
                                    * (1 - progress * 0.86))
                        )
                        .frame(
                            width: 92 + CGFloat(index % 3) * 32,
                            height: 38 + CGFloat(index % 4) * 11
                        )
                        .blur(radius: 18 + CGFloat(index % 3) * 5)
                        .offset(
                            x: cos(angle) * radius * (1 - progress * 0.42),
                            y: sin(angle) * radius * 0.72
                        )
                        .scaleEffect(primed ? 0.76 + progress * 0.52 : 0.34)
                        .rotationEffect(.degrees(Double(index % 4 - 2) * 9))
                }
                ForEach(0..<9, id: \.self) { index in
                    Image(systemName: "sparkle")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(
                            Color.white.opacity(
                                max(0, 0.94 * (1 - progress))
                            )
                        )
                        .offset(
                            x: CGFloat(index - 4) * 16,
                            y: -progress * (38 + CGFloat(index % 3) * 14)
                        )
                        .scaleEffect(primed ? 1.0 : 0.25)
                }
            }
        }
    }
}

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
        .stars,
        .balloons,
        .hearts,
        .confetti,
        .firework,
        .petals,
        .rainbow,
        .gift,
        .bubbles,
        .snow,
        .music,
        .fire,
        .bomb
    ]

    var effectTitle: String {
        switch self {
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
                VStack(spacing: 10) {
                    Image(systemName: selection.symbol)
                        .font(.system(size: 42, weight: .semibold))
                        .foregroundStyle(Color(uiColor: .systemBlue))
                    Text(selection.title)
                        .font(systemTextFont(
                            15,
                            .semibold,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(C.label)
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
            ZStack {
                Color.black.opacity(entered && !exited ? 0.12 : 0)
                    .ignoresSafeArea()

                Text(playback.text.isEmpty
                     ? sendEffectCopy(
                        "星光",
                        "Starlight",
                        "Звёздный свет"
                     )
                     : playback.text)
                    .font(.system(
                        size: min(42, max(30, proxy.size.width * 0.09)),
                        weight: .heavy,
                        design: .rounded
                    ))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.46)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                Color.white,
                                Color(hex: 0xC7E9FF),
                                Color(hex: 0x77C6FF)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(
                        color: Color(hex: 0x7CC8FF).opacity(0.62),
                        radius: 18
                    )
                    .scaleEffect(exited ? 1.06 : (entered ? 1 : 0.72))
                    .opacity(exited ? 0 : (entered ? 1 : 0))
                    .blur(radius: entered ? 0 : 14)
                    .padding(.horizontal, 28)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .allowsHitTesting(false)
        .task(id: playback.id) {
            withAnimation(
                .interactiveSpring(
                    response: 0.46,
                    dampingFraction: 0.72,
                    blendDuration: 0.04
                )
            ) {
                entered = true
            }
            do {
                try await Task.sleep(nanoseconds: 1_450_000_000)
            } catch {
                return
            }
            withAnimation(.easeOut(duration: 0.32)) {
                exited = true
            }
            try? await Task.sleep(nanoseconds: 360_000_000)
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

    var body: some View {
        GeometryReader { proxy in
            let origin = playback.origin ?? CGPoint(
                x: proxy.size.width - 54,
                y: proxy.size.height - 112
            )
            ZStack {
                effectMarks
            }
            .position(origin)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .allowsHitTesting(false)
        .task(id: playback.id) {
            withAnimation(.easeOut(duration: 0.92)) {
                progress = 1
            }
            try? await Task.sleep(nanoseconds: 1_020_000_000)
            guard !Task.isCancelled else { return }
            onFinished(playback.id)
        }
    }

    @ViewBuilder
    private var effectMarks: some View {
        switch playback.effect {
        case .slam:
            ZStack {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .stroke(
                            Color(uiColor: .systemBlue)
                                .opacity(0.62 * (1 - progress)),
                            lineWidth: 2.4
                        )
                        .frame(width: 54, height: 54)
                        .scaleEffect(
                            1.55 - progress * 0.72
                            + CGFloat(index) * 0.16
                        )
                }
                Circle()
                    .fill(Color.white.opacity(0.72 * (1 - progress)))
                    .frame(width: 24, height: 24)
                    .scaleEffect(0.6 + progress * 0.9)
            }
            .blur(radius: (1 - progress) * 1.8)

        case .loud:
            ZStack {
                ForEach(0..<4, id: \.self) { index in
                    Circle()
                        .stroke(
                            Color(uiColor: .systemBlue)
                                .opacity(
                                    (0.56 - CGFloat(index) * 0.08)
                                        * (1 - progress)
                                ),
                            lineWidth: 2.2
                        )
                        .frame(width: 46, height: 46)
                        .scaleEffect(
                            0.55 + progress * (1.15 + CGFloat(index) * 0.36)
                        )
                }
            }

        case .gentle:
            ZStack {
                Circle()
                    .fill(
                        Color(uiColor: .systemBlue)
                            .opacity(0.18 * (1 - progress))
                    )
                    .frame(width: 72, height: 72)
                    .scaleEffect(0.72 + progress * 0.35)
                ForEach(0..<6, id: \.self) { index in
                    Image(systemName: index.isMultiple(of: 2)
                          ? "sparkle"
                          : "heart.fill")
                        .font(.system(size: index.isMultiple(of: 2) ? 10 : 8))
                        .foregroundStyle(
                            Color(uiColor: .systemBlue)
                                .opacity(0.72 * (1 - progress))
                        )
                        .offset(
                            x: CGFloat((index % 3) - 1) * 19
                                + sin(CGFloat(index) * 1.7) * 5,
                            y: -progress * (30 + CGFloat(index) * 5)
                        )
                }
            }

        case .invisibleInk:
            ZStack {
                ForEach(0..<5, id: \.self) { index in
                    Capsule()
                        .fill(
                            Color.dyn(0xB9C7D8, 0x6A7380)
                                .opacity((0.28 - CGFloat(index) * 0.035)
                                    * (1 - progress))
                        )
                        .frame(
                            width: 54 + CGFloat(index % 2) * 16,
                            height: 16 + CGFloat(index % 3) * 4
                        )
                        .blur(radius: 10)
                        .offset(
                            x: sin(CGFloat(index) * 1.8) * 12,
                            y: CGFloat(index - 2) * 9
                        )
                        .scaleEffect(0.78 + progress * 0.42)
                }
                ForEach(0..<4, id: \.self) { index in
                    Image(systemName: "sparkle")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(
                            Color.white.opacity(0.82 * (1 - progress))
                        )
                        .offset(
                            x: CGFloat(index - 2) * 17,
                            y: -progress * 24
                        )
                }
            }
        }
    }
}

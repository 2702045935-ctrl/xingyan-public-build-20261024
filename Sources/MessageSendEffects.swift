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
    @State private var previewPhase: CGFloat = 0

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

    var body: some View {
        ZStack {
            ZStack {
                NativeUltraThinFrostedSurface(
                    shape: AnyShape(Rectangle()),
                    showsEdge: false
                )
                Color.dyn(0xF3F3F7, 0x0A0A0C)
                    .opacity(0.88)
            }
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Button(action: onCancel) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(C.label)
                            .frame(width: 44, height: 44)
                            .background(
                                Circle().fill(Color.primary.opacity(0.075))
                            )
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(Tr("关闭"))

                    Spacer(minLength: 0)
                    tabSelector
                    Spacer(minLength: 0)

                    Color.clear
                        .frame(width: 44, height: 44)
                }
                .padding(.horizontal, 16)
                .padding(.top, max(8, L.safeTop))

                Spacer(minLength: 10)

                previewCard
                    .padding(.horizontal, 20)

                Spacer(minLength: 16)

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
                    Text(sendEffectCopy(
                        "发送效果",
                        "Send with Effect",
                        "Отправить с эффектом"
                    ))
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
                .buttonStyle(XDesignPressStyle())
                .accessibilityLabel(sendEffectCopy(
                    "发送效果",
                    "Send with Effect",
                    "Отправить с эффектом"
                ))
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, max(18, L.safeBottom + 14))
            }
        }
        .transition(.opacity)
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

    private var tabSelector: some View {
        HStack(spacing: 2) {
            ForEach(MessageSendEffectTab.allCases) { item in
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    tab = item
                    selection = item.defaultSelection
                } label: {
                    Text(item.title)
                        .font(systemTextFont(
                            13.5,
                            tab == item ? .semibold : .medium,
                            relativeTo: .subheadline
                        ))
                        .foregroundStyle(tab == item ? C.label : C.subLabel)
                        .frame(width: 86, height: 32)
                        .background(
                            Capsule().fill(
                                tab == item
                                    ? Color.dyn(0xFFFFFF, 0x2E2E32)
                                    : Color.clear
                            )
                        )
                }
                .buttonStyle(XDesignPressStyle())
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Capsule().fill(Color.primary.opacity(0.075)))
    }

    private var previewCard: some View {
        ZStack {
            RadialGradient(
                colors: [
                    Color.white.opacity(0.20),
                    Color(uiColor: .systemBlue).opacity(0.07),
                    Color.clear
                ],
                center: .center,
                startRadius: 12,
                endRadius: 190
            )
            SendEffectLivePreview(
                selection: selection,
                text: previewText.isEmpty
                    ? sendEffectCopy(
                        "今晚一起看烟花",
                        "Watch the fireworks tonight",
                        "Давай посмотрим фейерверк"
                    )
                    : previewText,
                phase: previewPhase
            )
        }
        .frame(height: 220)
        .task(id: selection) {
            previewPhase = 0
            try? await Task.sleep(nanoseconds: 24_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(
                .easeInOut(duration: 0.94)
                    .repeatForever(autoreverses: true)
            ) {
                previewPhase = 1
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
            VStack(spacing: 7) {
                optionThumbnail(option)
                    .frame(width: 72, height: 54)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                selected
                                    ? Color(uiColor: .systemBlue).opacity(0.12)
                                    : Color.primary.opacity(0.045)
                            )
                    )
                    .clipShape(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                        .stroke(
                            selected
                                ? Color(uiColor: .systemBlue).opacity(0.80)
                                : Color.primary.opacity(0.07),
                            lineWidth: selected ? 1.6 : 0.6
                        )
                    }

                Text(option.title)
                    .font(systemTextFont(
                        12,
                        selected ? .semibold : .medium,
                        relativeTo: .caption1
                    ))
                    .foregroundStyle(selected ? C.label : C.subLabel)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    .frame(width: 82)
            }
            .frame(width: 82)
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle())
        .accessibilityLabel(option.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    @ViewBuilder
    private func optionThumbnail(
        _ option: MessageSendEffectSelection
    ) -> some View {
        if option == .fullscreenText {
            Text(sendEffectCopy("文字", "Text", "Текст"))
                .font(systemTextFont(
                    14,
                    .black,
                    relativeTo: .subheadline
                ))
                .tracking(-0.04)
                .foregroundStyle(C.label)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if option.isNone {
            Image(systemName: "xmark")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(C.subLabel)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            SendEffectPreviewArtwork(selection: option, phase: 0.58)
                .frame(maxWidth: 68, maxHeight: 48)
                .clipped()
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

private struct SendEffectLivePreview: View {
    let selection: MessageSendEffectSelection
    let text: String
    let phase: CGFloat

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if selection == .fullscreenText {
                    Text(text)
                        .font(systemTextFont(
                            29,
                            .bold,
                            relativeTo: .title1
                        ))
                        .tracking(-0.03)
                        .foregroundStyle(C.label)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .minimumScaleFactor(0.46)
                        .scaleEffect(0.94 + 0.08 * phase)
                        .opacity(0.86 + 0.14 * phase)
                        .padding(.horizontal, 28)
                } else if selection.isNone {
                    EffectMessageBubble(text: text)
                        .opacity(0.94)
                } else {
                    SendEffectPreviewArtwork(
                        selection: selection,
                        phase: phase
                    )
                    .frame(
                        width: proxy.size.width,
                        height: proxy.size.height
                    )
                    .clipped()

                    bubble
                }
            }
            .frame(
                width: proxy.size.width,
                height: proxy.size.height
            )
        }
        .frame(height: 220)
    }

    @ViewBuilder
    private var bubble: some View {
        let style = bubbleStyle
        EffectMessageBubble(text: text)
            .scaleEffect(style.scale)
            .offset(y: style.y)
            .rotationEffect(.degrees(style.rotation))
            .blur(radius: style.blur)
            .opacity(style.opacity)
            .shadow(
                color: Color(uiColor: .systemBlue).opacity(style.glow),
                radius: style.glowRadius,
                y: 4
            )
    }

    private var bubbleStyle: (
        scale: CGFloat,
        y: CGFloat,
        rotation: Double,
        blur: CGFloat,
        opacity: Double,
        glow: Double,
        glowRadius: CGFloat
    ) {
        switch selection {
        case .screen:
            return (
                0.98 + 0.03 * phase,
                2 - 4 * phase,
                0,
                0,
                1,
                0.20,
                8
            )
        case .bubble(.slam):
            return (
                0.86 + 0.18 * phase,
                -30 + 27 * phase,
                0,
                0,
                1,
                0.36,
                18
            )
        case .bubble(.loud):
            return (
                0.96 + 0.20 * phase,
                -2,
                0,
                0,
                1,
                0.42,
                24
            )
        case .bubble(.gentle):
            return (
                0.98 + 0.04 * phase,
                8 - 20 * phase,
                -1.8 + 3.4 * phase,
                0,
                1,
                0.30,
                22
            )
        case .bubble(.invisibleInk):
            return (
                1,
                0,
                0,
                10 * phase,
                1,
                0.12,
                8
            )
        case .fullscreenText, .none:
            return (1, 0, 0, 0, 1, 0, 0)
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
                beam.move(to: CGPoint(x: size.width * 0.46, y: -20))
                beam.addLine(to: CGPoint(x: center.x - 130, y: center.y + 96))
                beam.addLine(to: CGPoint(x: center.x + 130, y: center.y + 96))
                beam.addLine(to: CGPoint(x: size.width * 0.54, y: -20))
                beam.closeSubpath()
                context.fill(
                    beam,
                    with: .linearGradient(
                        Gradient(colors: [
                            Color.white.opacity(0.28),
                            Color(uiColor: .systemBlue).opacity(0.10),
                            Color.clear
                        ]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: center.x, y: center.y + 100)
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
                    let rect = CGRect(x: x - 12, y: y - 17, width: 24, height: 31)
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color(colors[index % colors.count].opacity(0.78))
                    )
                    var string = Path()
                    string.move(to: CGPoint(x: x, y: y + 14))
                    string.addLine(to: CGPoint(x: x + 2, y: y + 34))
                    context.stroke(
                        string,
                        with: .color(Color.white.opacity(0.28)),
                        lineWidth: 0.8
                    )
                }
            case .screen(.confetti):
                let colors: [Color] = [
                    Color(hex: 0xFF5D73), Color(hex: 0xFFD60A),
                    Color(hex: 0x5E5CE6), Color(hex: 0x32D583),
                    Color(hex: 0xFF9F0A), Color(hex: 0x64D2FF)
                ]
                for index in 0..<26 {
                    let f = CGFloat(index)
                    let drift = (phase * 1.35 + f * 0.083)
                        .truncatingRemainder(dividingBy: 1)
                    let x = 24 + CGFloat((index * 61) % 330)
                    let y = -18 + drift * (size.height + 42)
                    let angle = drift * .pi * 3 + f * 0.7
                    context.drawLayer { layer in
                        layer.translateBy(x: x, y: y)
                        layer.rotate(by: .radians(angle))
                        let w: CGFloat = index % 3 == 0 ? 7 : 4.5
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
                            with: .color(colors[index % colors.count].opacity(0.82))
                        )
                    }
                }
            case .screen(.hearts):
                let heart = context.resolve(Image(systemName: "heart.fill"))
                for index in 0..<10 {
                    let f = CGFloat(index)
                    let drift = (phase + f * 0.11)
                        .truncatingRemainder(dividingBy: 1)
                    let x = 40 + CGFloat((index * 53) % 270)
                        + sin(drift * .pi * 2 + f) * 8
                    let y = size.height + 12 - drift * (size.height + 30)
                    context.opacity = 0.84 * (1 - abs(drift - 0.5) * 1.2)
                    context.draw(
                        heart,
                        at: CGPoint(x: x, y: y),
                        anchor: .center
                    )
                }
                context.opacity = 1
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
                    CGPoint(x: size.width * 0.28, y: size.height * 0.34),
                    CGPoint(x: size.width * 0.72, y: size.height * 0.30)
                ]
                for (burstIndex, burst) in bursts.enumerated() {
                    let p = (phase + CGFloat(burstIndex) * 0.28)
                        .truncatingRemainder(dividingBy: 1)
                    let radius = 18 + p * 58
                    for ray in 0..<16 {
                        let angle = CGFloat(ray) * .pi * 2 / 16
                        let inner = radius * 0.46
                        var path = Path()
                        path.move(to: CGPoint(
                            x: burst.x + cos(angle) * inner,
                            y: burst.y + sin(angle) * inner
                        ))
                        path.addLine(to: CGPoint(
                            x: burst.x + cos(angle) * radius,
                            y: burst.y + sin(angle) * radius
                        ))
                        context.stroke(
                            path,
                            with: .color(
                                (ray.isMultiple(of: 2)
                                    ? Color(hex: 0xFFD66B)
                                    : Color(hex: 0x76C9FF))
                                    .opacity(
                                        Double(0.76 * (1 - p * 0.72))
                                    )
                            ),
                            lineWidth: 2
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

    @State private var entered = false
    @State private var expanded = false
    @State private var exited = false

    var body: some View {
        GeometryReader { proxy in
            let fontSize = min(84, max(46, proxy.size.width * 0.158))
            let center = CGPoint(
                x: proxy.size.width / 2,
                y: proxy.size.height * 0.48
            )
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
                width: start.x - center.x,
                height: start.y - center.y
            )
            ZStack {
                Color.black.opacity(
                    entered && !exited ? 0.68 : 0
                )
                    .ignoresSafeArea()

                RadialGradient(
                    colors: [
                        Color.white.opacity(0.20),
                        Color(hex: 0x74B8FF).opacity(0.18),
                        Color(hex: 0x7B6CFF).opacity(0.08),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 8,
                    endRadius: max(
                        proxy.size.width,
                        proxy.size.height
                    ) * 0.62
                )
                .opacity(entered && !exited ? 1 : 0)
                .scaleEffect(expanded ? 1.08 : 0.86)

                Text(playback.text.isEmpty
                     ? sendEffectCopy(
                        "短信",
                        "Messages",
                        "Сообщения"
                     )
                     : playback.text)
                    .font(.system(
                        size: fontSize,
                        weight: .black,
                        design: .rounded
                    ))
                    .tracking(-0.055)
                    .multilineTextAlignment(.center)
                    .lineLimit(4)
                    .minimumScaleFactor(0.34)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [
                                .white,
                                Color(hex: 0xF2F8FF),
                                .white
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .shadow(
                        color: Color(hex: 0x7BC2FF).opacity(0.42),
                        radius: 30
                    )
                    .shadow(
                        color: Color.black.opacity(0.56),
                        radius: 4,
                        y: 3
                    )
                    .padding(.horizontal, 24)
                    .scaleEffect(
                        exited
                            ? 0.84
                            : (entered ? (expanded ? 1.0 : 1.085) : 0.18)
                    )
                    .offset(
                        x: entered ? 0 : startOffset.width,
                        y: (entered ? 0 : startOffset.height)
                            + (exited ? -20 : 0)
                    )
                    .rotation3DEffect(
                        .degrees(exited ? -3 : (entered ? 0 : 12)),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.42
                    )
                    .opacity(
                        exited ? 0 : (entered ? 1 : 0)
                    )
                    .blur(
                        radius: exited ? 9 : (entered ? 0 : 13)
                    )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .offset(
                y: expanded && !exited
                    ? -sin((expanded ? 1 : 0) * .pi) * 1.5
                    : 0
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .task(id: playback.id) {
            entered = false
            expanded = false
            exited = false
            try? await Task.sleep(nanoseconds: 24_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(
                .interactiveSpring(
                    response: 0.44,
                    dampingFraction: 0.72,
                    blendDuration: 0.04
                )
            ) {
                entered = true
            }
            try? await Task.sleep(nanoseconds: 480_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.58)) {
                expanded = true
            }
            try? await Task.sleep(nanoseconds: 900_000_000)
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
    let onFinished: (UUID) -> Void

    @State private var primed = false
    @State private var started = false
    @State private var startDate = Date()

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

                ZStack {
                    Color.black
                        .opacity(backdropOpacity(progress))
                        .ignoresSafeArea()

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
                    .offset(x: pose.offsetX, y: pose.offsetY)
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
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .task(id: playback.id) {
            started = false
            primed = false
            startDate = Date()
            try? await Task.sleep(nanoseconds: 18_000_000)
            guard !Task.isCancelled else { return }
            started = true
            triggerHaptic()
            withAnimation(
                .spring(response: 0.34, dampingFraction: 0.74)
            ) {
                primed = true
            }
            if playback.effect == .slam {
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

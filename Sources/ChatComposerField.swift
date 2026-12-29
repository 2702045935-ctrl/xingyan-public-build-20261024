import SwiftUI
import UIKit

final class ComposerTextView: UITextView {
    private static let centerBounceWidth: CGFloat = 112
    private var lastLayoutSize = CGSize.zero

    var onLayout: (() -> Void)?
    var onTapBounce: (() -> Void)?

    override func touchesBegan(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        let location = touches.first?.location(in: self)
        super.touchesBegan(touches, with: event)
        guard isUserInteractionEnabled,
              let location,
              shouldTriggerCenterBounce(at: location) else { return }
        // Keep the visual rebound out of UIKit's touch-dispatch stack. The
        // text view must stay free to start editing, place the caret and
        // update marked text before SwiftUI publishes the scale animation.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.isUserInteractionEnabled else { return }
            self.onTapBounce?()
        }
    }

    private func shouldTriggerCenterBounce(at location: CGPoint) -> Bool {
        guard bounds.width > 1,
              bounds.height > 1,
              bounds.contains(location) else { return false }
        // A 112pt island in the middle of the native text field gives the
        // requested tactile rebound without stealing taps near either edge.
        // Compact editors collapse the island while preserving both margins.
        let width = min(
            Self.centerBounceWidth,
            max(0, bounds.width - 32)
        )
        guard width > 0 else { return false }
        return abs(location.x - bounds.midX) <= width / 2
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != lastLayoutSize else { return }
        lastLayoutSize = bounds.size
        if bounds.height > 1, bounds.width > 20 {
            layoutManager.ensureLayout(for: textContainer)
            let used = ceil(layoutManager.usedRect(for: textContainer).height)
            // Keep the insertion point on the same baseline as the placeholder
            // before the first character exists. An empty text layout reports
            // zero used height, which would otherwise park the caret low and
            // make it jump upward on the first keystroke.
            let measured = max(used, ceil(font?.lineHeight ?? 0))
            let verticalInset = max(0, floor((bounds.height - measured) / 2))
            if abs(textContainerInset.top - verticalInset) > 0.5 {
                textContainerInset = UIEdgeInsets(
                    top: verticalInset,
                    left: 0,
                    bottom: verticalInset,
                    right: 0
                )
            }
        }
        onLayout?()
    }
}

func chatComposerUIFont(_ size: CGFloat = 17) -> UIFont {
    let scaled = max(9, (size * fontScale * CareMode.scale).rounded())
    return .systemFont(ofSize: scaled, weight: .regular)
}

private func composerTypingAttributes(
    font: UIFont,
    color: UIColor
) -> [NSAttributedString.Key: Any] {
    let paragraph = NSMutableParagraphStyle()
    paragraph.lineSpacing = 1.5
    paragraph.lineBreakMode = .byWordWrapping
    return [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: paragraph
    ]
}

final class ComposerTapBounceController: ObservableObject {
    @Published private(set) var scale: CGFloat = 1
    @Published private(set) var focusScale: CGFloat = 1
    @Published private(set) var sendScale: CGFloat = 1
    @Published private(set) var voiceScale: CGFloat = 1
    private var resetTask: Task<Void, Never>?
    private var focusTask: Task<Void, Never>?
    private var sendTask: Task<Void, Never>?
    private var pulseGeneration = 0

    deinit {
        resetTask?.cancel()
        focusTask?.cancel()
        sendTask?.cancel()
    }

    var renderedScale: CGFloat {
        scale * focusScale * sendScale * voiceScale
    }

    func pulse(reduceMotion: Bool) {
        resetTask?.cancel()
        pulseGeneration &+= 1
        let generation = pulseGeneration
        guard !reduceMotion else {
            if scale != 1 {
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    scale = 1
                }
            }
            return
        }

        // Every new press owns the animation from a clean base. Cancelling the
        // prior task prevents overlapping springs from stacking or keeping a
        // long-lived animation transaction alive while the field gains focus.
        if scale != 1 {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                scale = 1
            }
        }
        resetTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(nanoseconds: 12_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled,
                  let self,
                  self.pulseGeneration == generation else { return }
            withAnimation(.easeOut(duration: 0.052)) {
                self.scale = 0.92
            }
            do {
                try await Task.sleep(nanoseconds: 52_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled,
                  self.pulseGeneration == generation else { return }
            withAnimation(
                .interactiveSpring(
                    response: 0.42,
                    dampingFraction: 0.28,
                    blendDuration: 0.015
                )
            ) {
                self.scale = 1
            }
        }
    }

    func pulseFocus(_ focused: Bool, reduceMotion: Bool) {
        focusTask?.cancel()
        guard !reduceMotion else {
            if focusScale != 1 {
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    focusScale = 1
                }
            }
            return
        }
        focusTask = Task { @MainActor [weak self] in
            guard let self else { return }
            withAnimation(.easeOut(duration: 0.045)) {
                self.focusScale = focused ? 0.920 : 0.966
            }
            do {
                try await Task.sleep(nanoseconds: 45_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            withAnimation(
                .interactiveSpring(
                    response: focused ? 0.46 : 0.36,
                    dampingFraction: focused ? 0.28 : 0.42,
                    blendDuration: 0.02
                )
            ) {
                self.focusScale = 1
            }
        }
    }

    func pulseSend(reduceMotion: Bool) {
        sendTask?.cancel()
        guard !reduceMotion else {
            if sendScale != 1 {
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    sendScale = 1
                }
            }
            return
        }
        sendTask = Task { @MainActor [weak self] in
            guard let self else { return }
            withAnimation(.easeOut(duration: 0.045)) {
                self.sendScale = 0.915
            }
            do {
                try await Task.sleep(nanoseconds: 45_000_000)
            } catch {
                return
            }
            guard !Task.isCancelled else { return }
            withAnimation(
                .interactiveSpring(
                    response: 0.50,
                    dampingFraction: 0.26,
                    blendDuration: 0.015
                )
            ) {
                self.sendScale = 1
            }
        }
    }

    func setVoiceHold(_ pressed: Bool, reduceMotion: Bool) {
        guard !reduceMotion else {
            if voiceScale != 1 {
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    voiceScale = 1
                }
            }
            return
        }
        withAnimation(
            pressed
                ? .easeOut(duration: 0.065)
                : .interactiveSpring(
                    response: 0.46,
                    dampingFraction: 0.28,
                    blendDuration: 0.015
                )
        ) {
            voiceScale = pressed ? 0.920 : 1
        }
    }
}

struct ComposerTapBounceModifier: ViewModifier {
    @ObservedObject var controller: ComposerTapBounceController
    let baseScale: CGFloat
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        content.scaleEffect(
            baseScale * (reduceMotion ? 1 : controller.renderedScale),
            anchor: .bottom
        )
    }
}

/// Xingyan's send control keeps the brand jewel for non-chat surfaces and an
/// exact native Messages blue-arrow treatment for the chat chrome.
/// The compact geometry stays legible in the inline composer, the full-screen
/// editor, voice preview and Moments comment field.
struct XingyanSendButtonSurface: View {
    var side: CGFloat = 36
    var clearGlass = false
    var imessage = false
    var islandDark: Bool? = nil
    var active = true
    var armed = false
    var progress: CGFloat = 0
    var progressTint: Color = OrbitTheme.jadeHighlight

    private var colors: [Color] {
        guard active else {
            return [
                Color(hex: 0xB9BEC5).opacity(0.76),
                Color(hex: 0x838B94).opacity(0.68)
            ]
        }
        if let islandDark {
            return islandDark
                ? [
                    Color(hex: 0xFFE0A8),
                    Color(hex: 0xFFA28F),
                    Color(hex: 0xC85E53)
                ]
                : [
                    Color(hex: 0xFFB891),
                    Color(hex: 0xD96D5B),
                    Color(hex: 0xA9473A)
                ]
        }
        if clearGlass {
            return [
                Color(hex: 0x555A61),
                Color(hex: 0x24282D),
                Color(hex: 0x0B0C0E)
            ]
        }
        return [
            Color(hex: 0x5BE1A4),
            Color(hex: 0x24C986),
            Color(hex: 0x117F59)
        ]
    }

    private var glow: Color {
        if let islandDark {
            return NearbyIslandPalette.coral(islandDark)
        }
        return clearGlass ? Color.black : Color(hex: 0x20BE7B)
    }

    @ViewBuilder
    var body: some View {
        if imessage {
            imessageSurface
        } else {
            brandSurface
        }
    }

    private var imessageSurface: some View {
        ZStack {
            NativeUltraThinFrostedSurface(
                shape: AnyShape(Circle()),
                showsEdge: true,
                edgeColor: active
                    ? Color(uiColor: .systemBlue).opacity(0.28)
                    : Color.primary.opacity(0.08)
            )

            Image(systemName: armed ? "checkmark" : "arrow.up")
                .font(.system(
                    size: max(13, side * 0.44),
                    weight: .bold
                ))
                .foregroundStyle(
                    active ? Color(uiColor: .systemBlue) : Color.secondary
                )
                .scaleEffect(active ? 1 : 0.84)
                .rotationEffect(.degrees(armed ? -8 : 0))
                .animation(
                    .interactiveSpring(
                        response: 0.26,
                        dampingFraction: 0.62,
                        blendDuration: 0.04
                    ),
                    value: active
                )
                .animation(
                    .interactiveSpring(
                        response: 0.22,
                        dampingFraction: 0.70,
                        blendDuration: 0.04
                    ),
                    value: armed
                )

            if progress > 0.01 {
                Circle()
                    .trim(from: 0, to: min(1, progress))
                    .stroke(
                        Color(uiColor: .systemBlue).opacity(0.92),
                        style: StrokeStyle(
                            lineWidth: 2,
                            lineCap: .round
                        )
                    )
                    .rotationEffect(.degrees(-90))
                    .padding(2)
            }
        }
        .frame(width: side, height: side)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    private var brandSurface: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: colors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(active ? 0.24 : 0.12),
                            Color.clear
                        ],
                        center: .top,
                        startRadius: 0,
                        endRadius: side * 0.78
                    )
                )

            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(active ? 0.50 : 0.32),
                            Color.white.opacity(0.08),
                            Color.black.opacity(active ? 0.15 : 0.05)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.65
                )

            Canvas { context, size in
                let w = size.width
                let h = size.height
                let ink = Color.white.opacity(
                    active ? 0.98 : 0.68
                )
                let stroke = StrokeStyle(
                    lineWidth: max(2.0, size.width * 0.105),
                    lineCap: .round,
                    lineJoin: .round
                )

                if armed {
                    var check = Path()
                    check.move(to: CGPoint(x: 0.22 * w, y: 0.51 * h))
                    check.addLine(to: CGPoint(x: 0.42 * w, y: 0.71 * h))
                    check.addLine(to: CGPoint(x: 0.78 * w, y: 0.31 * h))
                    context.stroke(check, with: .color(ink), style: stroke)
                } else {
                    var stem = Path()
                    stem.move(to: CGPoint(x: 0.50 * w, y: 0.80 * h))
                    stem.addLine(to: CGPoint(x: 0.50 * w, y: 0.25 * h))
                    context.stroke(stem, with: .color(ink), style: stroke)

                    var head = Path()
                    head.move(to: CGPoint(x: 0.25 * w, y: 0.49 * h))
                    head.addLine(to: CGPoint(x: 0.50 * w, y: 0.23 * h))
                    head.addLine(to: CGPoint(x: 0.75 * w, y: 0.49 * h))
                    context.stroke(head, with: .color(ink), style: stroke)
                }
            }
            .frame(width: side * 0.56, height: side * 0.56)

            if progress > 0.01 {
                Circle()
                    .trim(from: 0, to: min(1, progress))
                    .stroke(
                        progressTint,
                        style: StrokeStyle(
                            lineWidth: 2.4,
                            lineCap: .round
                        )
                    )
                    .rotationEffect(.degrees(-90))
                    .padding(-4)
            }
        }
        .frame(width: side, height: side)
        .shadow(
            color: glow.opacity(active ? 0.20 : 0.06),
            radius: side * 0.15,
            y: side * 0.06
        )
        .shadow(
            color: Color.black.opacity(active ? 0.10 : 0.04),
            radius: 1,
            y: 0.6
        )
        .accessibilityHidden(true)
    }
}

struct FullScreenComposerView: View {
    @Binding var text: String
    let bridge: ChatComposerBridge
    let tint: Color
    let morphNamespace: Namespace.ID
    let onClose: () -> Void
    let onSend: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var focused = true
    @State private var chromeVisible = true
    @State private var chromeTask: Task<Void, Never>?
    @State private var pull = CGFloat.zero
    @State private var sendDragActive = false
    @State private var tapBounce = ComposerTapBounceController()

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var editorShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
    }

    private var pullProgress: CGFloat {
        min(1, max(0, pull / 58))
    }

    private var isSendArmed: Bool {
        pullProgress >= 0.74
    }

    private var header: some View {
        HStack(spacing: 14) {
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                onClose()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(C.label)
                    .frame(width: 40, height: 40)
                    .background {
                        Circle().fill(
                            scheme == .dark
                                ? Color.black.opacity(0.36)
                                : C.label.opacity(0.065)
                        )
                    }
                    .overlay {
                        Circle().strokeBorder(
                            C.hairline.opacity(0.68),
                            lineWidth: 0.55
                        )
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("收起"))

            VStack(alignment: .leading, spacing: 2) {
                Text(Tr("全屏编辑"))
                    .font(pf(17.5, .semibold))
                    .foregroundStyle(C.label)
                HStack(spacing: 5) {
                    Circle()
                        .fill(C.green)
                        .frame(width: 5.5, height: 5.5)
                    Text(Tr("草稿已自动保存"))
                }
                    .font(pf(11.5, .medium))
                    .foregroundStyle(C.subLabel)
            }

            Spacer(minLength: 8)

            sendButton
        }
        .opacity(chromeVisible ? 1 : 0.28)
        .offset(y: chromeVisible ? 0 : -4)
    }

    private var editor: some View {
        ZStack(alignment: .topLeading) {
            if text.isEmpty {
                Text(Tr("输入消息"))
                    .font(Font(chatComposerUIFont(19)))
                    .foregroundStyle(C.subLabel.opacity(0.72))
                    .padding(.top, 24)
                    .padding(.leading, 24)
                    .allowsHitTesting(false)
            }

            ChatComposerTextField(
                text: $text,
                focused: $focused,
                bridge: bridge,
                font: chatComposerUIFont(19),
                tintColor: UIColor(tint),
                textColor: UIColor(C.label),
                minHeight: 44,
                maxHeight: 10_000,
                onHeightChange: { _ in },
                onBeginEditing: { revealChrome() },
                onTapBounce: {
                    tapBounce.pulse(reduceMotion: reduceMotion)
                },
                onScroll: handleScroll
            )
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
                .frame(
                    maxWidth: .infinity,
                    maxHeight: .infinity,
                    alignment: .topLeading
                )
                .tint(tint)
                .accessibilityLabel(Tr("消息内容"))

            LinearGradient(
                colors: [
                    C.pageBg.opacity(scheme == .dark ? 0.30 : 0.22),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 24)
            .allowsHitTesting(false)

            VStack {
                Spacer()
                LinearGradient(
                    colors: [
                        Color.clear,
                        C.pageBg.opacity(scheme == .dark ? 0.28 : 0.18)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 28)
                .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            NativeMediaGlassSurface(
                shape: AnyShape(editorShape),
                interactive: true,
                tint: scheme == .dark
                    ? Color.black.opacity(0.30)
                    : nil
            )
            .matchedGeometryEffect(
                id: "composer-expanded-surface",
                in: morphNamespace,
                isSource: true
            )
            .modifier(
                ComposerTapBounceModifier(
                    controller: tapBounce,
                    baseScale: 1,
                    reduceMotion: reduceMotion
                )
            )
        }
        .overlay {
            editorShape.stroke(
                C.hairline.opacity(scheme == .dark ? 0.42 : 0.30),
                lineWidth: 0.6
            )
        }
        .clipShape(editorShape)
        .shadow(
            color: Color.black.opacity(scheme == .dark ? 0.24 : 0.09),
            radius: 18,
            y: 10
        )
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Text("\(text.count) \(Tr("字"))")
                .font(pf(12.5, .medium).monospacedDigit())
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                Image(systemName: isSendArmed
                      ? "checkmark.circle.fill"
                      : "arrow.up.circle")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(tint)
                Text(isSendArmed ? Tr("松手发送") : Tr("上拉发送 · 支持长文"))
            }
            .font(pf(12))
        }
        .foregroundStyle(C.subLabel)
        .padding(.horizontal, 8)
        .frame(height: 34)
        .opacity(chromeVisible ? 1 : 0.28)
        .offset(y: chromeVisible ? 0 : 4)
    }

    private var sendButton: some View {
        let progress = pullProgress
        return ZStack {
            XingyanSendButtonSurface(
                side: 38,
                imessage: true,
                active: !trimmed.isEmpty,
                armed: isSendArmed,
                progress: progress,
                progressTint: OrbitTheme.jadeHighlight
            )
            .scaleEffect(1 + progress * 0.08)
        }
        .frame(width: 46, height: 46)
        .contentShape(Circle())
        .allowsHitTesting(!trimmed.isEmpty)
        .opacity(trimmed.isEmpty ? 0.36 : 1)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let movement = max(
                        abs(value.translation.width),
                        abs(value.translation.height)
                    )
                    if movement > 7 {
                        sendDragActive = true
                    }
                    guard sendDragActive,
                          value.translation.height < 0 else { return }
                    let next = min(64, -value.translation.height)
                    if next >= 43, pull < 43 {
                        UIImpactFeedbackGenerator(style: .medium)
                            .impactOccurred(intensity: 0.72)
                    }
                    pull = next
                }
                .onEnded { value in
                    let wasPull = sendDragActive && isSendArmed
                    let wasTap = !sendDragActive
                        && abs(value.translation.width) < 8
                        && abs(value.translation.height) < 8
                    withAnimation(
                        reduceMotion
                            ? nil
                            : .interactiveSpring(
                                response: 0.32,
                                dampingFraction: 0.76
                            )
                    ) {
                        pull = 0
                    }
                    sendDragActive = false
                    if wasPull {
                        sendNow(strongHaptic: true)
                    } else if wasTap {
                        sendNow(strongHaptic: false)
                    }
                }
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Tr("发送"))
        .accessibilityHint(Tr("点按发送，或上拉发送"))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction {
            sendNow(strongHaptic: false)
        }
    }

    private func sendNow(strongHaptic: Bool) {
        guard !trimmed.isEmpty else { return }
        let generator = UIImpactFeedbackGenerator(
            style: strongHaptic ? .medium : .light
        )
        generator.impactOccurred(intensity: strongHaptic ? 0.90 : 0.72)
        onSend()
    }

    private func handleScroll() {
        if chromeVisible && !reduceMotion {
            withAnimation(.easeOut(duration: 0.18)) {
                chromeVisible = false
            }
        }
        chromeTask?.cancel()
        chromeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 760_000_000)
            guard !Task.isCancelled else { return }
            revealChrome()
        }
    }

    private func revealChrome() {
        chromeTask?.cancel()
        chromeTask = nil
        if !chromeVisible {
            withAnimation(
                reduceMotion
                    ? nil
                    : .interactiveSpring(
                        response: 0.42,
                        dampingFraction: 0.86
                    )
            ) {
                chromeVisible = true
            }
        }
    }

    var body: some View {
        ZStack {
            C.pageBg.ignoresSafeArea()
            LinearGradient(
                colors: [
                    tint.opacity(scheme == .dark ? 0.055 : 0.035),
                    Color.clear,
                    Color.black.opacity(scheme == .dark ? 0.06 : 0)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 16) {
                header
                    .padding(.horizontal, 18)
                    .padding(.top, 10)

                editor
                    .padding(.horizontal, 16)

                footer
                    .padding(.horizontal, 18)
                    .padding(.bottom, 10)
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.985, anchor: .bottom)))
        .task {
            await Task.yield()
            focused = true
        }
        .onDisappear {
            chromeTask?.cancel()
            chromeTask = nil
        }
    }
}

@MainActor
final class ChatComposerBridge: ObservableObject {
    fileprivate weak var textView: UITextView?
    fileprivate var onTextMutation: ((String) -> Void)?
    private var lastSelection = NSRange(location: 0, length: 0)

    fileprivate func attach(_ view: UITextView,
                            onTextMutation: ((String) -> Void)? = nil) {
        textView = view
        if let onTextMutation {
            self.onTextMutation = onTextMutation
        }
        restoreSelection(in: view)
    }

    fileprivate func restoreSelection(in view: UITextView) {
        let count = (view.text ?? "").utf16.count
        if count == 0, lastSelection.location > 0 {
            return
        }
        let location = min(max(0, lastSelection.location), count)
        let length = min(
            max(0, lastSelection.length),
            count - location
        )
        let range = NSRange(location: location, length: length)
        if view.selectedRange != range {
            view.selectedRange = range
        }
        lastSelection = range
    }

    fileprivate func rememberSelection(in view: UITextView) {
        lastSelection = view.selectedRange
    }

    func insert(_ text: String) {
        replaceSelection(with: text)
    }

    func deleteBackward() {
        guard let view = textView else { return }
        let current = view.text ?? ""
        let selected = currentSelection(in: view, textCount: (current as NSString).length)

        if selected.length > 0 {
            replaceSelection(with: "")
            return
        }

        guard selected.location > 0,
              let cursor = Range(NSRange(location: selected.location, length: 0), in: current),
              let from = current.index(cursor.lowerBound, offsetBy: -1, limitedBy: current.startIndex)
        else { return }

        let range = from..<cursor.lowerBound
        let cursorUTF16 = current.utf16.distance(from: current.startIndex, to: from)
        let next = current.replacingCharacters(in: range, with: "")
        apply(next, cursorUTF16: cursorUTF16, to: view)
    }

    private func replaceSelection(with text: String) {
        guard let view = textView else { return }
        let current = view.text ?? ""
        let selected = currentSelection(in: view, textCount: (current as NSString).length)
        guard let range = Range(selected, in: current) else { return }

        let insertion = text as NSString
        let next = current.replacingCharacters(in: range, with: text)
        let cursor = selected.location + insertion.length
        apply(next, cursorUTF16: cursor, to: view)
    }

    private func currentSelection(in view: UITextView, textCount: Int) -> NSRange {
        rememberSelection(in: view)
        let upper = max(0, textCount)
        let location = min(max(0, lastSelection.location), upper)
        let length = min(max(0, lastSelection.length), upper - location)
        return NSRange(location: location, length: length)
    }

    private func apply(_ text: String, cursorUTF16: Int, to view: UITextView) {
        view.text = text

        let upper = (text as NSString).length
        let safe = min(max(0, cursorUTF16), upper)
        let selection = NSRange(location: safe, length: 0)
        view.selectedRange = selection
        lastSelection = selection
        view.scrollRangeToVisible(selection)
        onTextMutation?(text)
    }
}

struct ChatComposerTextField: UIViewRepresentable {
    @Binding var text: String
    @Binding var focused: Bool
    let bridge: ChatComposerBridge
    let font: UIFont
    let tintColor: UIColor
    let textColor: UIColor
    let minHeight: CGFloat
    let maxHeight: CGFloat
    let onHeightChange: (CGFloat) -> Void
    let onBeginEditing: () -> Void
    let onTapBounce: () -> Void
    var onScroll: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> ComposerTextView {
        let view = ComposerTextView()
        view.delegate = context.coordinator
        view.backgroundColor = .clear
        view.isScrollEnabled = true
        view.showsVerticalScrollIndicator = false
        view.alwaysBounceVertical = false
        view.textContainerInset = .zero
        view.textContainer.lineFragmentPadding = 0
        view.textContainer.widthTracksTextView = true
        view.font = font
        view.tintColor = tintColor
        view.textColor = textColor
        view.typingAttributes = composerTypingAttributes(
            font: font,
            color: textColor
        )
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        bridge.attach(view) { [weak coordinator = context.coordinator] value in
            coordinator?.parent.text = value
        }
        view.onLayout = { [weak view, weak coordinator = context.coordinator] in
            guard let view, let coordinator else { return }
            coordinator.reportHeight(view)
        }
        view.onTapBounce = { [weak coordinator = context.coordinator] in
            coordinator?.parent.onTapBounce()
        }
        return view
    }

    func updateUIView(_ view: ComposerTextView, context: Context) {
        context.coordinator.parent = self
        if bridge.textView !== view {
            bridge.attach(view) { [weak coordinator = context.coordinator] value in
                coordinator?.parent.text = value
            }
        }
        let fontChanged = view.font != font
        if fontChanged {
            view.font = font
        }
        if view.tintColor != tintColor {
            view.tintColor = tintColor
        }
        let colorChanged = view.textColor != textColor
        if colorChanged {
            view.textColor = textColor
        }

        var textReplaced = false
        if view.text != text {
            let selected = view.selectedRange
            view.text = text
            let length = (view.text as NSString).length
            let location = min(selected.location, length)
            let rangeLength = min(selected.length, length - location)
            view.selectedRange = NSRange(location: location, length: rangeLength)
            bridge.rememberSelection(in: view)
            textReplaced = true
        }
        if fontChanged || colorChanged || textReplaced {
            view.typingAttributes = composerTypingAttributes(
                font: font,
                color: textColor
            )
        }

        context.coordinator.syncFirstResponder(view)

        if fontChanged || textReplaced {
            context.coordinator.reportHeight(view)
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var parent: ChatComposerTextField
        private var lastHeight: CGFloat = 0
        private var pendingHeight: CGFloat?
        private var heightDeliveryScheduled = false
        private var focusSyncScheduled = false
        private var lastDesiredFocus: Bool?
        private var pendingFocus: Bool?

        init(parent: ChatComposerTextField) {
            self.parent = parent
        }

        /// `focused` is the user's intent, not a mirror of UIKit's current
        /// responder. Only act when that intent actually changes, and let the
        /// newest intent replace an older queued one. This prevents a stale
        /// `focused == false` update from resigning a field the user just
        /// tapped while the keyboard is still transitioning.
        func syncFirstResponder(_ view: UITextView) {
            let desired = parent.focused
            guard desired != lastDesiredFocus || pendingFocus != nil else {
                return
            }
            if !desired, !view.isFirstResponder, !focusSyncScheduled {
                lastDesiredFocus = false
                pendingFocus = nil
                return
            }
            pendingFocus = desired
            guard !focusSyncScheduled else { return }
            focusSyncScheduled = true
            DispatchQueue.main.async { [weak self, weak view] in
                guard let self, let view else { return }
                self.focusSyncScheduled = false
                let target = self.pendingFocus ?? desired
                self.pendingFocus = nil
                guard view.window != nil else {
                    self.lastDesiredFocus = nil
                    self.pendingFocus = target
                    return
                }
                self.lastDesiredFocus = target
                if target {
                    if !view.isFirstResponder {
                        if !view.becomeFirstResponder() {
                            self.lastDesiredFocus = nil
                        }
                    }
                } else if view.isFirstResponder {
                    if self.parent.focused {
                        self.syncFirstResponder(view)
                        return
                    }
                    if !view.resignFirstResponder() {
                        self.lastDesiredFocus = nil
                    }
                }
                if self.parent.focused != target {
                    self.syncFirstResponder(view)
                }
            }
        }

        @objc func textChanged(_ view: UITextView) {
            parent.text = view.text ?? ""
            parent.bridge.rememberSelection(in: view)
            reportHeight(view)
        }

        func textViewDidChange(_ textView: UITextView) {
            textChanged(textView)
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            parent.focused = true
            if focusSyncScheduled {
                pendingFocus = true
            }
            lastDesiredFocus = true
            parent.bridge.rememberSelection(in: textView)
            parent.onBeginEditing()
            reportHeight(textView)
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            parent.focused = false
            if focusSyncScheduled {
                pendingFocus = false
            }
            lastDesiredFocus = false
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            parent.bridge.rememberSelection(in: textView)
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            parent.onScroll?()
        }

        func reportHeight(_ view: UITextView, force: Bool = false) {
            let width = max(1, view.bounds.width)
            guard width > 20 else { return }
            view.layoutManager.ensureLayout(for: view.textContainer)
            let fitting = ceil(view.layoutManager.usedRect(for: view.textContainer).height)
            let next = min(parent.maxHeight, max(parent.minHeight, ceil(fitting)))
            guard force || abs(next - lastHeight) > 0.5 else { return }
            lastHeight = next
            pendingHeight = next
            guard !heightDeliveryScheduled else { return }
            heightDeliveryScheduled = true
            DispatchQueue.main.async {
                self.heightDeliveryScheduled = false
                guard let value = self.pendingHeight else { return }
                self.pendingHeight = nil
                self.parent.onHeightChange(value)
            }
        }
    }
}

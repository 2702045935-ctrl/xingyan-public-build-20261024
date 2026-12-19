import SwiftUI
import UIKit

final class ComposerTextView: UITextView {
    var onLayout: (() -> Void)?
    var onTapBounce: (() -> Void)?

    override func touchesBegan(
        _ touches: Set<UITouch>,
        with event: UIEvent?
    ) {
        super.touchesBegan(touches, with: event)
        guard isUserInteractionEnabled else { return }
        // Keep the visual rebound out of UIKit's touch-dispatch stack. The
        // text view must stay free to start editing, place the caret and
        // update marked text before SwiftUI publishes the scale animation.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.isUserInteractionEnabled else { return }
            self.onTapBounce?()
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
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
    private var resetTask: Task<Void, Never>?

    deinit {
        resetTask?.cancel()
    }

    func pulse(reduceMotion: Bool) {
        resetTask?.cancel()
        guard !reduceMotion else {
            if scale != 1 { scale = 1 }
            return
        }
        if abs(scale - 0.935) > 0.001 {
            withAnimation(.easeOut(duration: 0.045)) {
                scale = 0.935
            }
        }
        resetTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 45_000_000)
            guard !Task.isCancelled, let self else { return }
            if self.scale != 1 {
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
    }
}

struct ComposerTapBounceModifier: ViewModifier {
    @ObservedObject var controller: ComposerTapBounceController
    let baseScale: CGFloat
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        content.scaleEffect(
            baseScale * (reduceMotion ? 1 : controller.scale),
            anchor: .bottom
        )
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
            Circle()
                .trim(from: 0, to: max(0.001, progress))
                .stroke(
                    tint,
                    style: StrokeStyle(
                        lineWidth: 2.6,
                        lineCap: .round
                    )
                )
                .rotationEffect(.degrees(-90))
                .opacity(progress > 0.01 ? 1 : 0)

            Circle()
                .fill(
                    LinearGradient(
                        colors: isSendArmed
                            ? [Color(hex: 0x3DDC74), C.green]
                            : [tint.opacity(0.94), tint],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 38, height: 38)
                .overlay {
                    Image(systemName: isSendArmed
                          ? "checkmark"
                          : "arrow.up")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                }
                .scaleEffect(1 + progress * 0.10)
                .shadow(
                    color: tint.opacity(0.30),
                    radius: 6,
                    y: 3
                )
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
                    .modifier(
                        ComposerTapBounceModifier(
                            controller: tapBounce,
                            baseScale: 1,
                            reduceMotion: reduceMotion
                        )
                    )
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
            DispatchQueue.main.async {
                self.parent.onHeightChange(next)
            }
        }
    }
}

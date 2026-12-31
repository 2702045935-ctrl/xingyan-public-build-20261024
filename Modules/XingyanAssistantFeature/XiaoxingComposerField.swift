import SwiftUI
import UIKit

final class XiaoxingNativeTextView: UITextView {
    private var lastLayoutSize = CGSize.zero
    var onLayout: (() -> Void)?

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != lastLayoutSize else { return }
        lastLayoutSize = bounds.size
        if bounds.width > 20, bounds.height > 1 {
            onLayout?()
        }
    }
}

@MainActor
final class XiaoxingComposerBridge: ObservableObject {
    @Published private(set) var isEmpty = true
    @Published private(set) var hasContent = false
    private(set) var text = ""
    var focused = false
    weak var textView: UITextView?
    private var lastSelection = NSRange(location: 0, length: 0)

    func attach(_ view: UITextView) {
        textView = view
        if view.text != text {
            view.text = text
        }
        restoreSelection(in: view)
    }

    func setText(_ value: String, focus: Bool? = nil) {
        updateText(value)
        if let view = textView {
            if view.text != value {
                view.text = value
                let length = (value as NSString).length
                let selection = NSRange(location: length, length: 0)
                view.selectedRange = selection
                lastSelection = selection
                view.scrollRangeToVisible(selection)
            }
        }
        if let focus {
            focused = focus
            if focus {
                textView?.becomeFirstResponder()
            } else {
                textView?.resignFirstResponder()
            }
        }
    }

    func updateText(_ value: String) {
        if text != value {
            text = value
        }
        let nextEmpty = value.isEmpty
        if isEmpty != nextEmpty {
            isEmpty = nextEmpty
        }
        let nextHasContent = !value.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
        if hasContent != nextHasContent {
            hasContent = nextHasContent
        }
    }

    func focus() {
        focused = true
        textView?.becomeFirstResponder()
    }

    func blur() {
        focused = false
        textView?.resignFirstResponder()
    }

    fileprivate func rememberSelection(in view: UITextView) {
        lastSelection = view.selectedRange
    }

    private func restoreSelection(in view: UITextView) {
        let count = (view.text ?? "").utf16.count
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
}

private func xiaoxingTypingAttributes(
    font: UIFont,
    color: UIColor
) -> [NSAttributedString.Key: Any] {
    let paragraph = NSMutableParagraphStyle()
    paragraph.lineSpacing = 3
    paragraph.lineBreakMode = .byWordWrapping
    return [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: paragraph
    ]
}

struct XiaoxingComposerTextField: UIViewRepresentable {
    let bridge: XiaoxingComposerBridge
    let font: UIFont
    let tintColor: UIColor
    let textColor: UIColor
    let minHeight: CGFloat
    let maxHeight: CGFloat
    let onHeightChange: (CGFloat) -> Void
    let onSubmit: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> XiaoxingNativeTextView {
        let view = XiaoxingNativeTextView()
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
        view.typingAttributes = xiaoxingTypingAttributes(
            font: font,
            color: textColor
        )
        view.returnKeyType = .send
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(
            .defaultLow,
            for: .horizontal
        )
        bridge.attach(view)
        view.text = bridge.text
        view.onLayout = { [weak view, weak coordinator = context.coordinator] in
            guard let view, let coordinator else { return }
            coordinator.reportHeight(view)
        }
        DispatchQueue.main.async {
            context.coordinator.reportHeight(view, force: true)
        }
        return view
    }

    func updateUIView(
        _ view: XiaoxingNativeTextView,
        context: Context
    ) {
        context.coordinator.parent = self
        if bridge.textView !== view {
            bridge.attach(view)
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
        if view.text != bridge.text {
            let selected = view.selectedRange
            view.text = bridge.text
            let length = (view.text as NSString).length
            let location = min(selected.location, length)
            let rangeLength = min(selected.length, length - location)
            view.selectedRange = NSRange(
                location: location,
                length: rangeLength
            )
            bridge.rememberSelection(in: view)
            textReplaced = true
        }
        if fontChanged || colorChanged || textReplaced {
            view.typingAttributes = xiaoxingTypingAttributes(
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
        var parent: XiaoxingComposerTextField
        private var lastHeight: CGFloat = 0
        private var pendingHeight: CGFloat?
        private var heightDeliveryScheduled = false
        private var lastDesiredFocus: Bool?
        private var pendingFocus: Bool?
        private var focusSyncScheduled = false

        init(parent: XiaoxingComposerTextField) {
            self.parent = parent
        }

        func textViewDidChange(_ textView: UITextView) {
            parent.bridge.updateText(textView.text ?? "")
            parent.bridge.rememberSelection(in: textView)
            reportHeight(textView)
        }

        func textViewDidBeginEditing(_ textView: UITextView) {
            parent.bridge.focused = true
            lastDesiredFocus = true
            parent.bridge.rememberSelection(in: textView)
            reportHeight(textView)
        }

        func textViewDidEndEditing(_ textView: UITextView) {
            parent.bridge.focused = false
            lastDesiredFocus = false
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            parent.bridge.rememberSelection(in: textView)
        }

        func textView(
            _ textView: UITextView,
            shouldChangeTextIn range: NSRange,
            replacementText text: String
        ) -> Bool {
            if text == "\n" {
                parent.onSubmit()
                return false
            }
            return true
        }

        func syncFirstResponder(_ view: UITextView) {
            let desired = parent.bridge.focused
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
                    if self.parent.bridge.focused {
                        self.syncFirstResponder(view)
                        return
                    }
                    if !view.resignFirstResponder() {
                        self.lastDesiredFocus = nil
                    }
                }
                if self.parent.bridge.focused != target {
                    self.syncFirstResponder(view)
                }
            }
        }

        func reportHeight(_ view: UITextView, force: Bool = false) {
            let width = max(1, view.bounds.width)
            guard width > 20 else { return }
            view.layoutManager.ensureLayout(for: view.textContainer)
            let fitting = ceil(
                view.layoutManager.usedRect(
                    for: view.textContainer
                ).height
            )
            let next = min(
                parent.maxHeight,
                max(parent.minHeight, fitting)
            )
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

struct XiaoxingComposerPlaceholder: View {
    @ObservedObject var bridge: XiaoxingComposerBridge
    let text: String

    var body: some View {
        if bridge.isEmpty {
            Text(text)
                .font(systemTextFont(16, .regular, relativeTo: .body))
                .foregroundStyle(C.subLabel.opacity(0.82))
                .lineLimit(2)
                .padding(.top, 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

struct XiaoxingComposerSendButton: View {
    @ObservedObject var bridge: XiaoxingComposerBridge
    let waitingReply: Bool
    let hasAttachment: Bool
    let onStop: () -> Void
    let onSend: () -> Void

    private let accent = Color(hex: 0x5668FF)

    private var canSend: Bool {
        bridge.hasContent || hasAttachment
    }

    var body: some View {
        Button {
            if waitingReply {
                onStop()
            } else {
                onSend()
            }
        } label: {
            Group {
                if waitingReply {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 11.5, weight: .bold))
                } else {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .bold))
                }
            }
            .foregroundStyle(
                waitingReply || canSend ? Color.white : C.subLabel
            )
            .frame(width: 36, height: 36)
            .background {
                ZStack {
                    if waitingReply || canSend {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(hex: 0x6AB5FF),
                                        Color(hex: 0x4F7DFF),
                                        Color(hex: 0x5A4FE0)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [
                                        Color.white.opacity(0.44),
                                        Color.clear
                                    ],
                                    center: .topLeading,
                                    startRadius: 0,
                                    endRadius: 22
                                )
                            )
                    } else {
                        XiaoxingGlassSurface(interactive: true)
                            .clipShape(Circle())
                    }
                }
            }
            .overlay {
                Circle()
                    .stroke(
                        Color.white.opacity(
                            waitingReply || canSend ? 0.28 : 0.42
                        ),
                        lineWidth: 0.55
                    )
            }
        }
        .buttonStyle(XDesignPressStyle(scale: 0.94))
        .disabled(!waitingReply && !canSend)
        .accessibilityLabel(
            waitingReply ? Tr("停止生成") : Tr("发送")
        )
    }
}

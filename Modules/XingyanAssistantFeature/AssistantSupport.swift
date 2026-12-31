import Foundation
import PhotosUI
import SwiftUI
import UIKit

public struct XiaoxingServiceTurn: Sendable {
    public let role: String
    public let content: String

    public init(role: String, content: String) {
        self.role = role
        self.content = content
    }
}

public typealias XiaoxingReplyHandler = (
    _ turns: [XiaoxingServiceTurn],
    _ deepThinking: Bool,
    _ webSearch: Bool,
    _ style: Int,
    _ capability: String?,
    _ attachmentTitle: String?,
    _ attachmentText: String?
) async throws -> String

private extension UIColor {
    convenience init(xaHex: UInt32) {
        self.init(
            red: CGFloat((xaHex >> 16) & 0xFF) / 255,
            green: CGFloat((xaHex >> 8) & 0xFF) / 255,
            blue: CGFloat(xaHex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(UIColor(xaHex: hex))
    }
}

enum C {
    private static func dynamic(
        _ light: UInt32,
        _ dark: UInt32
    ) -> Color {
        Color(UIColor { traits in
            UIColor(
                xaHex: traits.userInterfaceStyle == .dark ? dark : light
            )
        })
    }

    static let pageBg = dynamic(0xF8F8FA, 0x101012)
    static let cardBg = dynamic(0xFFFFFF, 0x1C1C1E)
    static let fieldBg = dynamic(0xECECF1, 0x252527)
    static let label = dynamic(0x17191C, 0xFFFFFF)
    static let subLabel = dynamic(0x72767D, 0x8E8E93)
    static let hairline = dynamic(0xDFDFE5, 0x343438)
}

private let xaEnglish: [String: String] = [
    "小星助手": "Xiaoxing Assistant",
    "本地预览": "Local preview",
    "准备就绪": "Ready",
    "连接中": "Connecting",
    "在线": "Online",
    "连接异常": "Connection issue",
    "对话记录": "Conversations",
    "正在朗读": "Reading aloud",
    "朗读": "Read aloud",
    "已识别图片文字": "Image text recognized",
    "字": "characters",
    "已读取文件": "File read",
    "文件已添加，未能提取正文":
        "File added, but no text could be extracted",
    "正在读取内容，请稍候": "Reading the file, please wait",
    "附件正文：": "Attachment text:",
    "这次没有连接上小星服务":
        "Couldn’t connect to Xiaoxing this time",
    "请检查网络后点“重新生成”。":
        "Check your connection, then tap Regenerate.",
    "图片生成暂未接入": "Image generation is not connected yet",
    "视频生成暂未接入": "Video generation is not connected yet",
    "拍照识字": "OCR from camera",
    "识别图中文字": "Recognize text in an image",
    "识别图片文字": "Recognize image text",
    "选择有文字的图片": "Choose an image with text",
    "暂未接入": "Not connected yet",
    "这些偏好会直接用于小星的真实回答。":
        "These preferences are sent with your Xiaoxing request.",
    "系统朗读": "System speech",
    "系统语音": "System voice",
    "清空本机对话": "Clear conversations on this device",
    "对话记录保存在本机；发送消息时会调用小星服务。":
        "Conversations stay on this device; messages are sent to Xiaoxing.",
    "没有语音识别权限，请在系统设置中允许":
        "Allow Speech Recognition in Settings to use voice input",
    "没有麦克风权限，请在系统设置中允许":
        "Allow Microphone access in Settings to use voice",
    "系统语音识别暂时不可用":
        "System speech recognition is unavailable",
    "麦克风正被占用，请稍后再试":
        "The microphone is busy. Try again shortly.",
    "麦克风还没有准备好，请再试一次":
        "The microphone is not ready. Try again.",
    "麦克风打不开，请检查系统设置":
        "Couldn’t open the microphone. Check Settings.",
    "没有听清，请再说一次":
        "I didn’t catch that. Please say it again.",
    "正在听…": "Listening…",
    "识别完成": "Transcription ready",
    "轻点开始": "Tap to start",
    "使用系统语音识别，实时转成文字":
        "Uses system speech recognition in real time",
    "停止并保留文字": "Stop and keep text",
    "开始说话": "Start speaking",
    "使用文字": "Use text",
    "小星 · 语音通话": "Xiaoxing · Voice call",
    "我在听": "I’m listening",
    "小星正在思考": "Xiaoxing is thinking",
    "小星正在回答": "Xiaoxing is answering",
    "语音暂时不可用": "Voice is unavailable",
    "小星服务还没有连接": "Xiaoxing is not connected",
    "通话已结束": "Call ended",
    "已静音": "Muted",
    "小星服务尚未连接": "Xiaoxing is not connected",
    "说完稍等片刻，小星会直接回答":
        "Pause when finished and Xiaoxing will answer",
    "返回": "Back",
    "历史对话": "History",
    "新对话": "New chat",
    "最近对话": "Recent chats",
    "常用能力": "Capabilities",
    "试试这样问我": "Try asking",
    "对话记录": "Conversations",
    "对话设置": "Chat settings",
    "智能体广场": "Agent gallery",
    "发送": "Send",
    "停止生成": "Stop",
    "添加内容": "Add content",
    "语音输入": "Voice input",
    "语音通话": "Voice call",
    "复制": "Copy",
    "分享": "Share",
    "完成": "Done",
    "清除": "Clear",
    "智能体": "Agents",
    "本地界面预览 · 暂未接入智能体":
        "Local UI preview · Agent not connected"
]

func Tr(_ zh: String) -> String {
    let display = zh.replacingOccurrences(of: "朋友圈", with: "生活圈")
    let raw = UserDefaults.standard.string(forKey: "chris.lang")
        ?? Locale.preferredLanguages.first?.lowercased()
        ?? "zh"
    if raw.lowercased().hasPrefix("en") {
        return xaEnglish[zh] ?? xaEnglish[display] ?? display
    }
    return display
}

func systemTextFont(
    _ size: CGFloat,
    _ weight: Font.Weight = .regular,
    relativeTo style: UIFont.TextStyle = .body
) -> Font {
    let preferred = max(11, size)
    let scaled = UIFontMetrics(forTextStyle: style).scaledValue(
        for: preferred
    )
    return .system(size: scaled.rounded(), weight: weight)
}

struct XDesignPressStyle: ButtonStyle {
    var scale: CGFloat = 0.98

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(
                .easeOut(duration: 0.10),
                value: configuration.isPressed
            )
    }
}

struct XiaoxingGlassMaterial: UIViewRepresentable {
    var interactive = false
    var clear = false
    var tint: UIColor? = nil

    @Environment(\.colorScheme) private var scheme
    @Environment(
        \.accessibilityReduceTransparency
    ) private var reduceTransparency

    func makeUIView(context: Context) -> UIVisualEffectView {
        let view = UIVisualEffectView(effect: nil)
        view.isUserInteractionEnabled = false
        updateUIView(view, context: context)
        return view
    }

    func updateUIView(
        _ view: UIVisualEffectView,
        context: Context
    ) {
        if !reduceTransparency, #available(iOS 26.0, *) {
            let glass = UIGlassEffect(
                style: clear ? .clear : .regular
            )
            glass.isInteractive = interactive
            glass.tintColor = tint
            view.effect = glass
            return
        }
        view.effect = UIBlurEffect(
            style: reduceTransparency
                ? .systemChromeMaterial
                : (scheme == .dark
                   ? .systemUltraThinMaterialDark
                   : .systemUltraThinMaterialLight)
        )
    }
}

struct XiaoxingGlassSurface: View {
    var interactive = false
    var clear = false
    var tint: UIColor? = nil

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        XiaoxingGlassMaterial(
            interactive: interactive,
            clear: clear,
            tint: tint
        )
        .overlay {
            LinearGradient(
                colors: [
                    Color.white.opacity(
                        scheme == .dark ? 0.045 : 0.22
                    ),
                    Color.clear,
                    Color.black.opacity(
                        scheme == .dark ? 0.10 : 0.018
                    )
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .allowsHitTesting(false)
        }
        .allowsHitTesting(false)
    }
}

extension View {
    @ViewBuilder
    func xiaoxingGlass<S: InsettableShape>(
        in shape: S,
        interactive: Bool = false,
        clear: Bool = false,
        tint: UIColor? = nil
    ) -> some View {
        self
            .background {
                XiaoxingGlassSurface(
                    interactive: interactive,
                    clear: clear,
                    tint: tint
                )
            }
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(
                    Color.white.opacity(0.45),
                    lineWidth: 0.55
                )
            }
    }
}

struct HairLine: View {
    var inset: CGFloat = 0
    var trailingInset: CGFloat = 0
    var color: Color = C.hairline

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: 0.5)
            .padding(.leading, inset)
            .padding(.trailing, trailingInset)
    }
}

enum SystemHaptics {
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func soft() {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }
}

enum L {
    private static var activeWindow: UIWindow? {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        let scene = scenes.first {
            $0.activationState == .foregroundActive
        } ?? scenes.first
        return scene?.windows.first(where: { $0.isKeyWindow })
            ?? scene?.windows.first
    }

    static var width: CGFloat {
        if let width = activeWindow?.bounds.width, width > 0 {
            return width
        }
        return UIScreen.main.bounds.width
    }

    static var height: CGFloat {
        if let height = activeWindow?.bounds.height, height > 0 {
            return height
        }
        return UIScreen.main.bounds.height
    }

    static var safeTop: CGFloat {
        activeWindow?.safeAreaInsets.top ?? 20
    }

    static var safeBottom: CGFloat {
        max(0, activeWindow?.safeAreaInsets.bottom ?? 0)
    }
}

struct PhotoPicker: UIViewControllerRepresentable {
    let onPicked: (UIImage) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPicked: onPicked)
    }

    func makeUIViewController(
        context: Context
    ) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(
            photoLibrary: .shared()
        )
        configuration.filter = .images
        configuration.selectionLimit = 1
        let picker = PHPickerViewController(
            configuration: configuration
        )
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(
        _ uiViewController: PHPickerViewController,
        context: Context
    ) {}

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let onPicked: (UIImage) -> Void

        init(onPicked: @escaping (UIImage) -> Void) {
            self.onPicked = onPicked
        }

        func picker(
            _ picker: PHPickerViewController,
            didFinishPicking results: [PHPickerResult]
        ) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else {
                return
            }
            provider.loadObject(ofClass: UIImage.self) {
                [weak self] object, _ in
                guard let image = object as? UIImage else { return }
                DispatchQueue.main.async {
                    self?.onPicked(image)
                }
            }
        }
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    let onPicked: (UIImage) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPicked: onPicked)
    }

    func makeUIViewController(
        context: Context
    ) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(
            .camera
        ) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(
        _ uiViewController: UIImagePickerController,
        context: Context
    ) {}

    final class Coordinator: NSObject,
                            UIImagePickerControllerDelegate,
                            UINavigationControllerDelegate {
        let onPicked: (UIImage) -> Void

        init(onPicked: @escaping (UIImage) -> Void) {
            self.onPicked = onPicked
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [
                UIImagePickerController.InfoKey: Any
            ]
        ) {
            picker.dismiss(animated: true)
            if let image = info[.originalImage] as? UIImage {
                DispatchQueue.main.async { [onPicked] in
                    onPicked(image)
                }
            }
        }

        func imagePickerControllerDidCancel(
            _ picker: UIImagePickerController
        ) {
            picker.dismiss(animated: true)
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(
        context: Context
    ) -> UIActivityViewController {
        UIActivityViewController(
            activityItems: items,
            applicationActivities: nil
        )
    }

    func updateUIViewController(
        _ uiViewController: UIActivityViewController,
        context: Context
    ) {}
}

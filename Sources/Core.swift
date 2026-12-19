import SwiftUI
import UIKit
import ImageIO
import CoreImage
import XingyanPerformanceCore

private struct SurfaceMotionActiveKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var surfaceMotionActive: Bool {
        get { self[SurfaceMotionActiveKey.self] }
        set { self[SurfaceMotionActiveKey.self] = newValue }
    }
}

enum MomentsPref {
    private static let key = "chris.momentsOn"

    static var isOn: Bool {
        if UserDefaults.standard.object(forKey: key) == nil { return true }
        return UserDefaults.standard.bool(forKey: key)
    }
    static func set(_ v: Bool) {
        UserDefaults.standard.set(v, forKey: key)

        NotificationCenter.default.post(name: .chrisUIPrefsChanged, object: nil)
    }
}

extension Notification.Name {

    static let chrisUIPrefsChanged = Notification.Name("chrisUIPrefsChanged")
    static let chrisChatRead = Notification.Name("chris.chatRead")
    static let chrisChatUnavailable = Notification.Name("chris.chatUnavailable")
    static let chrisChatAvailable = Notification.Name("chris.chatAvailable")
    static let chrisSwitchMainTab = Notification.Name("chris.switchMainTab")
    static let chrisExitMusicRoute = Notification.Name("chris.exitMusicRoute")
}

extension View {

    func copyOnLongPress(_ text: String, toast: ((String) -> Void)? = nil) -> some View {
        self.onLongPressGesture(minimumDuration: 0.4) {
            let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty else { return }
            UIPasteboard.general.string = t
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            toast?(Tr("已复制"))
        }
    }
}

enum AppInfo {

    static let version = (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "1.0"
    static let displayVersion = "7.0 Max"
    static let build: String = {
        let n = (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "1"
        let d = (Bundle.main.infoDictionary?["BuildDate"] as? String) ?? ""
        return d.isEmpty ? ("B" + n) : ("B" + n + " · " + d)
    }()

    static let deviceId: String = {
        let key = "chris.device.id"
        if let v = Keychain.get(key), !v.isEmpty { return v }
        let v = UUID().uuidString
        Keychain.set(v, for: key)
        return v
    }()

    static let deviceName: String =
        UIDevice.current.name.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? ""

    static let deviceMachine: String = {
        var sys = utsname()
        uname(&sys)
        let id = withUnsafePointer(to: &sys.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
        return id.isEmpty ? UIDevice.current.model : id
    }()

    static let deviceModel: String = friendlyModel(deviceMachine)
    private static func friendlyModel(_ id: String) -> String {
        let map: [String: String] = [
            "iPhone8,1": "iPhone 6s", "iPhone8,2": "iPhone 6s Plus",
            "iPhone8,4": "iPhone SE",
            "iPhone9,1": "iPhone 7", "iPhone9,3": "iPhone 7",
            "iPhone9,2": "iPhone 7 Plus", "iPhone9,4": "iPhone 7 Plus",
            "iPhone10,1": "iPhone 8", "iPhone10,4": "iPhone 8",
            "iPhone10,2": "iPhone 8 Plus", "iPhone10,5": "iPhone 8 Plus",
            "iPhone10,3": "iPhone X", "iPhone10,6": "iPhone X",
            "iPhone11,2": "iPhone XS", "iPhone11,4": "iPhone XS Max",
            "iPhone11,6": "iPhone XS Max", "iPhone11,8": "iPhone XR",
            "iPhone12,1": "iPhone 11", "iPhone12,3": "iPhone 11 Pro",
            "iPhone12,5": "iPhone 11 Pro Max", "iPhone12,8": "iPhone SE2",
            "iPhone13,1": "iPhone 12 mini", "iPhone13,2": "iPhone 12",
            "iPhone13,3": "iPhone 12 Pro", "iPhone13,4": "iPhone 12 Pro Max",
            "iPhone14,2": "iPhone 13 Pro", "iPhone14,3": "iPhone 13 Pro Max",
            "iPhone14,4": "iPhone 13 mini", "iPhone14,5": "iPhone 13",
            "iPhone14,6": "iPhone SE3", "iPhone14,7": "iPhone 14", "iPhone14,8": "iPhone 14 Plus",
            "iPhone15,2": "iPhone 14 Pro", "iPhone15,3": "iPhone 14 Pro Max",
            "iPhone15,4": "iPhone 15", "iPhone15,5": "iPhone 15 Plus",
            "iPhone16,1": "iPhone 15 Pro", "iPhone16,2": "iPhone 15 Pro Max",
            "iPhone17,3": "iPhone 16", "iPhone17,4": "iPhone 16 Plus",
            "iPhone17,1": "iPhone 16 Pro", "iPhone17,2": "iPhone 16 Pro Max",
            "iPhone17,5": "iPhone 16e",
            "iPhone18,3": "iPhone 17", "iPhone18,4": "iPhone Air",
            "iPhone18,1": "iPhone 17 Pro", "iPhone18,2": "iPhone 17 Pro Max",
            "iPhone18,5": "iPhone 17e",
            "iPad13,1": "iPad Air 4", "iPad13,2": "iPad Air 4",
            "iPad13,4": "iPad Pro 11 M1", "iPad13,5": "iPad Pro 11 M1",
            "iPad13,6": "iPad Pro 12.9 M1", "iPad13,7": "iPad Pro 12.9 M1",
            "iPad13,8": "iPad mini 6", "iPad13,9": "iPad mini 6",
            "iPad13,10": "iPad 10", "iPad13,11": "iPad 10",
            "iPad13,16": "iPad Air 5", "iPad13,17": "iPad Air 5",
            "iPad14,3": "iPad Pro 11 M2", "iPad14,4": "iPad Pro 11 M2",
            "iPad14,5": "iPad Pro 12.9 M2", "iPad14,6": "iPad Pro 12.9 M2",
            "iPad14,8": "iPad Air 11 M2", "iPad14,9": "iPad Air 13 M2",
            "iPad14,10": "iPad mini 7", "iPad14,11": "iPad mini 7",
            "iPad16,3": "iPad Pro 11 M4", "iPad16,4": "iPad Pro 11 M4",
            "iPad16,5": "iPad Pro 13 M4", "iPad16,6": "iPad Pro 13 M4"
        ]
        if let v = map[id] { return v }
        if id.lowercased().hasPrefix("ipad") { return "iPad · \(id)" }
        if id.lowercased().hasPrefix("iphone") { return "iPhone · \(id)" }
        return id.isEmpty ? UIDevice.current.model : id
    }

    static let deviceOs: String = "iOS " + UIDevice.current.systemVersion

    static let deviceKind: String = {
        switch UIDevice.current.userInterfaceIdiom {
        case .pad: return "tablet"
        case .mac: return "desktop"
        default:   return "phone"
        }
    }()

    static let deviceKindName: String = {
        switch deviceKind {
        case "tablet":  return "平板"
        case "desktop": return "电脑"
        default:        return "手机"
        }
    }()
}

enum UIConfig {
    private static var numbers: [String: CGFloat] = [:]
    private static var strings: [String: String] = [:]
    static var scale: CGFloat = 0.94

    static func num(_ key: String, _ def: CGFloat) -> CGFloat { numbers[key] ?? def }

    static func text(_ key: String, _ def: String) -> String {
        if let v = strings[key], !v.trimmingCharacters(in: .whitespaces).isEmpty { return v }
        return def
    }

    static func stringValue(_ key: String) -> String? {
        strings[key]
    }

    static func darkHex(_ key: String) -> UInt32? {
        guard let raw = strings[key] else { return nil }
        let parts = raw.split(separator: "|", omittingEmptySubsequences: false)
            .map { String($0).trimmingCharacters(in: .whitespaces) }
        let source = parts.count > 1 ? parts[1] : parts.first
        guard let source else { return nil }
        return UInt32(source.replacingOccurrences(of: "#", with: ""), radix: 16)
    }

    static func merge(_ values: [String: String]) {
        for (key, value) in values {
            strings[key] = value
        }
    }

    static func setDarkPageTheme(_ values: [String: String]) {
        /* 只做切换瞬间的本地预览；后台主题才是所有设备最终采用的唯一来源。 */
        merge(values)
    }

    static var avatarCircle: Bool {
        if numbers.keys.contains("avatarShape") {
            return num("avatarShape", 0) > 0
        }
        return UserDefaults.standard.bool(forKey: "appearance.avatarCircle")
    }

    static func setAvatarCircle(_ value: Bool) {
        numbers["avatarShape"] = value ? 1 : 0
        UserDefaults.standard.set(value, forKey: "appearance.avatarCircle")
    }

    static func color(_ key: String, _ light: UInt32, _ dark: UInt32) -> Color {
        guard let raw = strings[key] else { return Color.dyn(light, dark) }
        let parts = raw.split(separator: "|").map { String($0).trimmingCharacters(in: .whitespaces) }
        func hex(_ s: String) -> UInt32? { UInt32(s.replacingOccurrences(of: "#", with: ""), radix: 16) }
        let l = parts.count > 0 ? (hex(parts[0]) ?? light) : light
        let d = parts.count > 1 ? (hex(parts[1]) ?? l) : l
        return Color.dyn(l, d)
    }

    static func colorIfSet(_ key: String) -> Color? {
        guard let raw = strings[key], !raw.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        let parts = raw.split(separator: "|").map { String($0).trimmingCharacters(in: .whitespaces) }
        func hex(_ s: String) -> UInt32? { UInt32(s.replacingOccurrences(of: "#", with: ""), radix: 16) }
        guard let first = parts.first, let l = hex(first) else { return nil }
        let d = parts.count > 1 ? (hex(parts[1]) ?? l) : l
        return Color.dyn(l, d)
    }

    /* 页面画布和新版深色层级由客户端锁死；管理主题只保留浅色值，
       避免账号里的历史深色值重新登录后又把主页层级盖回去。 */
    static func fixedDark(_ key: String, _ light: UInt32, _ dark: UInt32) -> Color {
        guard let raw = strings[key], !raw.trimmingCharacters(in: .whitespaces).isEmpty else {
            return Color.dyn(light, dark)
        }
        let first = raw.split(separator: "|", omittingEmptySubsequences: false)
            .first.map(String.init)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let parsed = UInt32(first.replacingOccurrences(of: "#", with: ""), radix: 16)
        return Color.dyn(parsed ?? light, dark)
    }

    static func fixedLight(_ key: String, _ fallback: UInt32) -> Color {
        guard let raw = strings[key], !raw.trimmingCharacters(in: .whitespaces).isEmpty else {
            return Color(hex: fallback)
        }
        let first = raw.split(separator: "|", omittingEmptySubsequences: false)
            .first.map(String.init)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let parsed = UInt32(first.replacingOccurrences(of: "#", with: ""), radix: 16)
        return Color(hex: parsed ?? fallback)
    }

    static func apply(_ json: [String: Any]) {
        var n: [String: CGFloat] = [:]
        var s: [String: String] = [:]
        for (k, v) in json {
            if let d = v as? Double { n[k] = CGFloat(d) }
            else if let i = v as? Int { n[k] = CGFloat(i) }
            else if let b = v as? Bool { n[k] = b ? 1 : 0 }
            else if let t = v as? String { s[k] = t }
        }
        numbers = n
        strings = s
        if let sc = n["fontScale"], sc > 0.5, sc < 1.6 { scale = sc }
    }
}

enum L {

    /// 布局尺寸必须随前台窗口旋转实时读取。使用启动时的固定宽度，会让
    /// 横屏页面继续按竖屏宽度排版，并把标题栏按钮留在错误的位置。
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
        if let w = activeWindow?.bounds.width, w > 0 { return w }
        return UIScreen.main.bounds.width
    }

    static var height: CGFloat {
        if let h = activeWindow?.bounds.height, h > 0 { return h }
        return UIScreen.main.bounds.height
    }

    static var referenceWidth: CGFloat { min(width, height) }

    static var compactPhone: Bool { referenceWidth <= 375 }

    static var iOS27OrLater: Bool {
        ProcessInfo.processInfo.isOperatingSystemAtLeast(
            OperatingSystemVersion(majorVersion: 27, minorVersion: 0, patchVersion: 0)
        )
    }

    static func v(_ lo: CGFloat, _ vw: CGFloat, _ hi: CGFloat) -> CGFloat {
        min(max(lo, referenceWidth * vw / 100), hi)
    }

    static func o(_ key: String, _ def: CGFloat) -> CGFloat { UIConfig.num(key, def) }

    static var safeTop: CGFloat {
        activeWindow?.safeAreaInsets.top ?? 20
    }
    static var safeBottom: CGFloat {
        max(0, activeWindow?.safeAreaInsets.bottom ?? 0)
    }
    static var safeLeft: CGFloat {
        max(0, activeWindow?.safeAreaInsets.left ?? 0)
    }
    static var safeRight: CGFloat {
        max(0, activeWindow?.safeAreaInsets.right ?? 0)
    }

    static var navH: CGFloat {
        let def: CGFloat = compactPhone ? 42
            : ((referenceWidth >= 398 && referenceWidth <= 425)
                ? 48 : v(42, 11.4, 50))
        return o("navH", def)
    }
    static var tabH: CGFloat { o("tabH", 49) }
    static var tabIcon: CGFloat { o("tabIcon", compactPhone ? 23 : 24) }
    static var tabIconBox: CGFloat { o("tabIconBox", compactPhone ? 24 : 25) }
    static var tabLabel: CGFloat { o("tabLabel", compactPhone ? 10 : 11) }

    static var rowH: CGFloat { o("chatRowH", 72) }
    static var avatar: CGFloat {
        let larger = v(56, 15.5, 60)
        return max(o("chatAvatar", larger), larger)
    }
    static var rowPadL: CGFloat { o("chatPadL", 16) }
    static var rowPadR: CGFloat { o("chatPadR", 16) }
    static var rowGap: CGFloat { o("chatGap", 12) }

    static var rowPadTop: CGFloat { o("chatPadTop", 15) }

    static var rowTextGap: CGFloat { o("chatTextGap", 5) }
    static var rowNameSize: CGFloat { o("chatNameSize", 17) }
    static var rowPreviewSize: CGFloat { o("chatPreviewSize", 14) }
    static var rowTimeSize: CGFloat { o("chatTimeSize", 12) }
    static var searchBoxH: CGFloat { o("searchBoxH", 36) }
    static var searchPad: CGFloat { o("searchPad", 8) }

    static var dividerLeft: CGFloat { o("dividerLeft", 76) }

    static var ctRowH: CGFloat { o("ctRowH", 56) }
    static var ctAvatar: CGFloat { o("ctAvatar", 40) }
    static var ctPadL: CGFloat { o("ctPadL", 16) }
    static var ctGap: CGFloat { o("ctGap", 12) }
    static var ctIcon: CGFloat { o("ctIcon", 40) }
    static var ctNameSize: CGFloat { o("ctNameSize", 17) }
    static var ctHeadH: CGFloat { o("ctHeadH", 28) }
    static var ctHeadSize: CGFloat { o("ctHeadSize", 15) }
    static var ctIdxSize: CGFloat { o("ctIdxSize", 12.5) }
    static var ctIdxItemH: CGFloat { o("ctIdxItemH", 16.5) }

    static var ctSearchGap: CGFloat { o("contactsSearchGap", 10) }
    static var ctSearchIcon: CGFloat { o("contactsSearchIcon", 18) }
    static var ctSearchText: CGFloat { o("contactsSearchText", 17) }
    static var ctTextX: CGFloat { ctPadL + ctAvatar + ctGap }

    static var menuH: CGFloat { o("menuH", 56) }
    static var menuPadL: CGFloat { o("menuPadL", 18) }
    static var menuPadR: CGFloat { o("menuPadR", 16) }
    static var menuGap: CGFloat { o("menuGap", 18) }
    static var menuIcon: CGFloat { o("menuIcon", 22) }
    static var menuTextSize: CGFloat { o("menuTextSize", 17) }
    static var groupGap: CGFloat { o("groupGap", 8) }
    static var menuTextX: CGFloat { menuPadL + menuIcon + menuGap }

    static var menuLineInset: CGFloat { o("menuLineInset", 56) }

    static var msgPad: CGFloat { v(12, 3.1, 14) }

    static var chatAvatar: CGFloat { o("chatAvatar2", 40) }

    static var chatGapMsg: CGFloat { o("chatMsgGap", 9) }

    static var chatGap: CGFloat { o("chatGap", 10) }
    static var bubblePadH: CGFloat { o("bubblePadH", 13) }
    static var bubblePadV: CGFloat { o("bubblePadV", 10) }

    static var bubblePadHPill: CGFloat { bubblePadH + 3 }

    static var msgLineSpacing: CGFloat { o("msgLineSpacing", 5) }

    static var bubbleMaxW: CGFloat {
        o("bubbleMaxW", min(324, max(252, referenceWidth * 0.73)))
    }
    static var composerH: CGFloat { o("composerH", 56) }
    static var composerIconBox: CGFloat { o("composerIconBox", 33) }
    static var composerIcon: CGFloat { o("composerIcon", 28) }
    static var inputH: CGFloat { o("inputH", 39) }

    static var chatFontSize: CGFloat { o("chatFontSize", 17) }
    static var msgTimeSize: CGFloat { o("msgTimeSize", 12.5) }

    static var coverH: CGFloat {
        let configured = o("coverH", 380)
        guard width > height else { return configured }
        return min(configured, max(176, height * 0.48))
    }
    static var coverAvatar: CGFloat { v(52, 17.1, 72) }
    static var momentPadH: CGFloat { o("momentPadH", 22) }
    static var momentAvatar: CGFloat { o("momentAvatar", 44) }

    static var cdAvatar: CGFloat { o("cdAvatar", 64) }
    static var cdAvatarRadius: CGFloat { o("cdAvatarRadius", 6) }
    static var cdHeroPadTop: CGFloat { o("cdHeroPadTop", 27) }
    static var cdHeroPadBottom: CGFloat { o("cdHeroPadBottom", 29.5) }
    static var cdHeroPadH: CGFloat { o("cdHeroPadH", 16) }
    static var cdHeroGap: CGFloat { o("cdHeroGap", 16) }
    static var cdNameSize: CGFloat { o("cdNameSize", 20) }
    static var cdNameRowH: CGFloat { o("cdNameRowH", 22) }
    static var cdGender: CGFloat { o("cdGender", 14) }
    static var cdLineSize: CGFloat { o("cdLineSize", 15) }
    static var cdLineH: CGFloat { o("cdLineH", 22) }
    static var cdLineGap: CGFloat { o("cdLineGap", 6) }
    static var cdLabelW: CGFloat { o("cdLabelW", 80) }
    static var cdRowH: CGFloat { o("cdRowH", 22) }
    static var cdRowGap: CGFloat { o("cdRowGap", 8) }
    static var cdRowsPadV: CGFloat { o("cdRowsPadV", 13.5) }
    static var cdPadH: CGFloat { o("cdPadH", 16) }
    static var cdCardGap: CGFloat { o("cdCardGap", 8) }
    static var cdThumbRowTop: CGFloat { o("cdThumbRowTop", 15) }
    static var cdThumbRowBottom: CGFloat { o("cdThumbRowBottom", 15.5) }
    static var cdThumb: CGFloat { o("cdThumb", 48) }
    static var cdThumbGap: CGFloat { o("cdThumbGap", 8) }
    static var cdActH: CGFloat { o("cdActH", 55.6) }
    static var cdActSize: CGFloat { o("cdActSize", 17) }
    static var cdActGap: CGFloat { o("cdActGap", 6.5) }
    static var cdIcChatW: CGFloat { o("cdIcChatW", 19) }
    static var cdIcChatH: CGFloat { o("cdIcChatH", 19.7) }
    static var cdIcVideoW: CGFloat { o("cdIcVideoW", 20) }
    static var cdIcVideoH: CGFloat { o("cdIcVideoH", 21) }

    static var tfPadRowH: CGFloat { o("tfPadRowH", v(50, 13.6, 58)) }
    static var tfKeySize: CGFloat { o("tfKeySize", v(20, 6, 24)) }
    static var tfSendSize: CGFloat { o("tfSendSize", v(15, 4.3, 17)) }
    static var tfCnySize: CGFloat { o("tfCnySize", v(26, 7.6, 32)) }
    static var tfDigitSize: CGFloat { o("tfDigitSize", v(34, 10, 42)) }
    static var tfCellW: CGFloat { o("tfCellW", v(21, 6.6, 28)) }
    static var tfUnitSize: CGFloat { o("tfUnitSize", v(10.5, 3, 12.5)) }
    static var tfCaretH: CGFloat { o("tfCaretH", v(30, 9.4, 40)) }
    static var tfCaretW: CGFloat { o("tfCaretW", 2.5) }
    static var tfAvatar: CGFloat { o("tfAvatar", v(30, 9, 34)) }

    static var payHeadH: CGFloat { o("payHeadH", v(46, 12.9, 54)) }
    static var payPadH: CGFloat { o("payPadH", v(46, 13.1, 55)) }
    static var payPadFont: CGFloat { o("payPadFont", v(20, 5.7, 24)) }
    static var paySheetRadius: CGFloat { o("paySheetRadius", v(10, 3.2, 14)) }
    static var payPwdW: CGFloat { o("payPwdW", v(238, 70.8, 297)) }
    static var payPwdH: CGFloat { o("payPwdH", v(46, 12.4, 52)) }
    static var safeStripH: CGFloat { o("safeStripH", max(34, safeBottom)) }
}

enum AppCanvas {
    static func isDark(appearance: String, scheme: ColorScheme) -> Bool {
        switch appearance {
        case "dark":
            return true
        case "light":
            return false
        default:
            return scheme == .dark
        }
    }

    static func color(appearance: String, scheme: ColorScheme) -> Color {
        isDark(appearance: appearance, scheme: scheme)
            ? C.chatRowBg
            : C.luminousCanvas
    }
}

final class AvatarAmbientColorCache: @unchecked Sendable {
    static let shared = AvatarAmbientColorCache()
    private let cache = NSCache<NSString, UIColor>()

    func color(for path: String) -> UIColor? {
        cache.object(forKey: path as NSString)
    }

    func put(_ color: UIColor, for path: String) {
        cache.setObject(color, forKey: path as NSString)
    }
}

enum AvatarAmbientColorSampler {
    private static let context = CIContext(options: [
        .cacheIntermediates: false,
        .useSoftwareRenderer: false
    ])

    static func color(from image: UIImage) -> UIColor? {
        guard let input = CIImage(image: image),
              let filter = CIFilter(name: "CIAreaAverage") else {
            return nil
        }
        filter.setValue(input, forKey: kCIInputImageKey)
        filter.setValue(CIVector(cgRect: input.extent),
                        forKey: kCIInputExtentKey)
        guard let output = filter.outputImage else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        context.render(
            output,
            toBitmap: &pixel,
            rowBytes: 4,
            bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
            format: .RGBA8,
            colorSpace: CGColorSpaceCreateDeviceRGB()
        )

        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        UIColor(red: CGFloat(pixel[0]) / 255,
                green: CGFloat(pixel[1]) / 255,
                blue: CGFloat(pixel[2]) / 255,
                alpha: 1).getHue(&hue,
                                 saturation: &saturation,
                                 brightness: &brightness,
                                 alpha: &alpha)
        return UIColor(
            hue: hue,
            saturation: min(0.58, max(0.26, saturation * 1.12)),
            brightness: min(0.72, max(0.38, brightness * 0.88)),
            alpha: 1
        )
    }
}

enum AvatarAmbientColorWarmup {
    private static let lock = NSLock()
    private static var inFlight = Set<String>()

    static func prepare(_ path: String) {
        let value = path.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty,
              AvatarAmbientColorCache.shared.color(for: value) == nil else {
            return
        }
        lock.lock()
        guard inFlight.insert(value).inserted else {
            lock.unlock()
            return
        }
        lock.unlock()

        if let image = ImageStore.shared.getBestAvailable(
            ImageCacheKey.stablePath(value)
        ) {
            sample(value, image: image)
            return
        }
        guard let url = API.shared.assetURL(value) else {
            finish(value)
            return
        }
        Task {
            let data = try? await API.shared.assetData(url)
            var image: UIImage?
            if let data {
                image = await MainActor.run {
                    RemoteImage.downsampled(data, maxSide: 96)
                }
            }
            if let image {
                sample(value, image: image)
            } else {
                finish(value)
            }
        }
    }

    private static func sample(_ path: String, image: UIImage) {
        Task.detached(priority: .utility) {
            if let color = AvatarAmbientColorSampler.color(from: image) {
                AvatarAmbientColorCache.shared.put(color, for: path)
            }
            finish(path)
        }
    }

    private static func finish(_ path: String) {
        lock.lock()
        inFlight.remove(path)
        lock.unlock()
    }
}

struct AvatarAmbientCornerGlow: View {
    let path: String
    let base: Color
    let dark: Bool

    @State private var tint: Color?
    @State private var activePath = ""

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                if let tint {
                    RadialGradient(
                        stops: [
                            .init(color: tint.opacity(dark ? 0.23 : 0.16),
                                  location: 0),
                            .init(color: tint.opacity(dark ? 0.09 : 0.06),
                                  location: 0.46),
                            .init(color: .clear, location: 1)
                        ],
                        center: UnitPoint(x: 0.34, y: 0.38),
                        startRadius: 2,
                        endRadius: min(86, geo.size.width * 0.18)
                    )
                    .frame(width: min(168, geo.size.width * 0.38),
                           height: min(120, geo.size.height * 0.86))
                    .offset(y: -10)
                    .blendMode(dark ? .screen : .softLight)
                }

                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .clear, location: 0.54),
                        .init(color: base.opacity(dark ? 0.56 : 0.66),
                              location: 0.84),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .frame(width: geo.size.width,
                   height: geo.size.height,
                   alignment: .topLeading)
        }
        .background {
            RemoteImage(
                path: path,
                cacheKey: ImageCacheKey.stablePath(path),
                icon: "person.fill",
                maxSide: 96,
                onLoaded: { image in
                    updateTint(from: image)
                }
            )
            .frame(width: 1, height: 1)
            .opacity(0.001)
        }
        .clipped()
        .allowsHitTesting(false)
        .animation(.easeInOut(duration: 0.36), value: tint)
        .onAppear { prepareTint() }
        .onChange(of: path) { _ in prepareTint() }
    }

    private func prepareTint() {
        activePath = path
        if path.isEmpty {
            tint = nil
            return
        }
        if let cached = AvatarAmbientColorCache.shared.color(for: path) {
            tint = Color(uiColor: cached)
            return
        }
        AvatarAmbientColorWarmup.prepare(path)
        if let image = ImageStore.shared.getBestAvailable(
            ImageCacheKey.stablePath(path)
        ) {
            updateTint(from: image)
        }
    }

    private func updateTint(from image: UIImage) {
        if let cached = AvatarAmbientColorCache.shared.color(for: path) {
            tint = Color(uiColor: cached)
            return
        }
        let key = path
        Task.detached(priority: .utility) {
            guard let color = AvatarAmbientColorSampler.color(from: image) else {
                return
            }
            AvatarAmbientColorCache.shared.put(color, for: key)
            await MainActor.run {
                if activePath == key {
                    tint = Color(uiColor: color)
                }
            }
        }
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: 1
        )
    }
    static func dyn(_ light: UInt32, _ dark: UInt32) -> UIColor {
        UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        }
    }
}

extension Color {
    init(hex: UInt32) { self = Color(UIColor(hex: hex)) }

    init(hexString: String, fallback: UInt32 = 0x6F8A38) {
        let s = hexString.replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces)
        self = Color(UIColor(hex: UInt32(s, radix: 16) ?? fallback))
    }
    static func dyn(_ light: UInt32, _ dark: UInt32) -> Color { Color(UIColor.dyn(light, dark)) }
}

func colorDyn(_ raw: String?, light: UInt32, dark: UInt32) -> Color {
    let s = (raw ?? "").trimmingCharacters(in: .whitespaces)
    if s.isEmpty { return Color.dyn(light, dark) }
    let parts = s.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
    func hex(_ t: String) -> UInt32? {
        UInt32(t.replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces), radix: 16)
    }
    let l = hex(parts[0]) ?? light
    if parts.count > 1, let d = hex(parts[1]) { return Color.dyn(l, d) }
    return Color.dyn(l, dark)
}

enum C {

    static var luminousCanvas: Color {
        UIConfig.fixedDark("luminousCanvas", 0xF2F2F7, 0x191919)
    }
    static var luminousSurface: Color {
        UIConfig.fixedDark("luminousSurface", 0xFFFFFF, 0x1C1C1E)
    }
    static var pageBg      : Color { UIConfig.fixedDark("pageBg", 0xF2F2F7, 0x191919) }
    static var navBg       : Color { UIConfig.fixedDark("navBg", 0xF7F7FA, 0x191919) }
    static var tabBg       : Color { UIConfig.fixedDark("tabBg", 0xF7F7FA, 0x151517) }
    static var chrome      : Color { UIConfig.fixedDark("chrome", 0xF7F7FA, 0x151517) }
    static var cardBg      : Color { UIConfig.fixedDark("cardBg", 0xFFFFFF, 0x1C1C1E) }
    static var chatRowBg   : Color { UIConfig.fixedDark("chatRowBg", 0xFFFFFF, 0x191919) }
    static var pinnedBg    : Color { UIConfig.fixedDark("pinnedBg", 0xF5F5F8, 0x161618) }
    static var searchBg    : Color { UIConfig.fixedDark("searchBg", 0xE9E9EE, 0x1C1C1E) }

    static var fieldBg     : Color { UIConfig.fixedDark("fieldBg", 0xE9E9EE, 0x2C2C2E) }
    static var floatingSurface: Color {
        UIConfig.fixedDark("floatingSurface", 0xFFFFFF, 0x1C1C1E)
    }
    static var controlSurface: Color {
        UIConfig.fixedDark("controlSurface", 0xECECF1, 0x2C2C2E)
    }
    static var searchIcon  : Color { UIConfig.fixedDark("searchIcon", 0x7C8087, 0x8E8E93) }
    static var searchIcon2 : Color { UIConfig.fixedDark("searchIcon2", 0x6A6E75, 0xAEAEB2) }
    static let searchBorder = Color(UIColor { t in
        t.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.08) : UIColor(hex: 0xD8D8DE)
    })

    static let searchBorderChats = Color(UIColor { t in
        t.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.08) : UIColor.clear
    })
    static var name        : Color { UIConfig.fixedDark("nameColor", 0x17191C, 0xFFFFFF) }
    static var label       : Color { UIConfig.fixedDark("labelColor", 0x17191C, 0xFFFFFF) }
    static var preview     : Color { UIConfig.fixedDark("previewColor", 0x62666D, 0xAEAEB2) }
    static var time        : Color { UIConfig.fixedDark("timeColor", 0x888C93, 0x8E8E93) }

    static var ctIdxColor  : Color { UIConfig.color("ctIdxColor", 0x55575B, 0x8E8E93) }
    static var subLabel    : Color { UIConfig.fixedDark("subLabelColor", 0x72767D, 0x8E8E93) }
    static var hairline    : Color { UIConfig.fixedDark("lineColor", 0xE2E2E7, 0x2C2C2E) }
    static var navLine     : Color { UIConfig.fixedDark("navLineColor", 0xD8D8DE, 0x2C2C2E) }

    static var green       : Color { UIConfig.color("greenColor", 0x24C77F, 0x3AD48C) }
    static var red         : Color { UIConfig.color("redColor", 0xFA5151, 0xFA5151) }
    static var orange      : Color { green }
    static var tabInk      : Color { UIConfig.color("tabInkColor", 0x191919, 0xB5B5B5) }

    static var chatsTopBg  : Color { UIConfig.fixedDark("chatsTopBg", 0xF2F2F7, 0x191919) }

    static var chatsPageBg : Color { UIConfig.fixedDark("chatsPageBg", 0xF2F2F7, 0x191919) }
    static var chatsRowBg  : Color { UIConfig.fixedDark("chatsRowBg", 0xFFFFFF, 0x191919) }

    static var contactsBg  : Color { UIConfig.fixedDark("contactsBg", 0xF2F2F7, 0x191919) }

    static var discoverBg  : Color { UIConfig.fixedDark("discoverBg", 0xF2F2F7, 0x191919) }
    static var momentsBg   : Color { UIConfig.fixedDark("momentsBg", 0xF2F2F7, 0x151517) }

    static var discoverCardBg: Color { UIConfig.fixedDark("discoverCardBg", 0xFFFFFF, 0x1C1C1E) }

    static var meCardBg    : Color { UIConfig.fixedDark("meCardBg", 0xFFFFFF, 0x1C1C1E) }

    static var bubbleMine  : Color { UIConfig.color("bubbleMineColor", 0x2B5D88, 0x2B618C) }
    static var bubbleOther : Color { UIConfig.fixedDark("bubbleOtherColor", 0xF5F5F8, 0x242628) }
    static var bubbleText  : Color { UIConfig.fixedDark("bubbleTextColor", 0x17191C, 0xFFFFFF) }

    static var msgTime     : Color { UIConfig.fixedDark("msgTimeColor", 0x888C93, 0x8E8E93) }

    static var chatTimeBg  : Color { UIConfig.fixedDark("chatTimeBg", 0xE9E9EE, 0x1C1C1E) }
    static var chatTimeInk : Color { UIConfig.fixedDark("chatTimeColor", 0x888C93, 0x8E8E93) }

    static var link        : Color { UIConfig.color("linkColor", 0x576B95, 0x7D90A9) }
    static let arrow       = Color.dyn(0x888C93, 0x8E8E93)
    static let ringInk     = Color(UIColor { t in
        t.userInterfaceStyle == .dark
            ? UIColor(red: 1, green: 1, blue: 1, alpha: 0.78)
            : UIColor(red: 25 / 255, green: 25 / 255, blue: 26 / 255, alpha: 0.62)
    })
    static let iconGray    = Color.dyn(0x6F6F6F, 0x9A9A9A)

    static var chatBarIcon : Color { UIConfig.color("chatBarIcon", 0x4A4A4A, 0x9A9A9A) }

    static var tabTitle0: String { UIConfig.text("tabTitle0", "聊天") }
    static var tabTitle1: String { UIConfig.text("tabTitle1", "通讯录") }
    static var tabTitleVideo: String { UIConfig.text("tabTitleVideo", "视频") }
    static var tabTitle2: String { UIConfig.text("tabTitleWorld", "世界") }
    static var tabTitle3: String { UIConfig.text("tabTitleMe", "我的") }

    static let loginBg     = Color(hex: 0x111111)
    static let loginCard   = Color(hex: 0x191919)
    static let loginText   = Color(hex: 0xEDEDED)
    static let loginGray   = Color(hex: 0x7F7F7F)
    static let loginLink   = Color(hex: 0x7D90A9)
    static let loginGreen  = Color(hex: 0x1DC9BD)
}

enum AppFontPrefs {
    private static let familyKey = "chris.appFontFamily"
    private static let scaleKey = "chris.appFontScale"
    private static var cachedFamily = (UserDefaults.standard.string(forKey: familyKey) ?? "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    private static var cachedScale: CGFloat = {
        let raw = UserDefaults.standard.double(forKey: scaleKey)
        guard raw >= 0.80, raw <= 1.40 else { return 1 }
        return CGFloat(raw)
    }()

    static var family: String { cachedFamily }

    static var scale: CGFloat { cachedScale }

    static func setFamily(_ value: String) {
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
        cachedFamily = clean
        UserDefaults.standard.set(clean, forKey: familyKey)
    }

    static func setScale(_ value: CGFloat) {
        cachedScale = min(1.40, max(0.80, value))
        UserDefaults.standard.set(Double(cachedScale), forKey: scaleKey)
    }
}

@MainActor
final class AppFontStore: ObservableObject {
    static let shared = AppFontStore()

    @Published private(set) var revision = 0
    private(set) var family = AppFontPrefs.family
    private(set) var scale = AppFontPrefs.scale

    private init() {}

    func setFamily(_ value: String, canChoose: Bool) {
        guard canChoose else { return }
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let available = clean.isEmpty || UIFont.familyNames.contains(clean)
        guard available else { return }
        family = clean
        AppFontPrefs.setFamily(clean)
        changed()
    }

    func setScale(_ value: CGFloat) {
        scale = min(1.40, max(0.80, value))
        AppFontPrefs.setScale(scale)
        changed()
    }

    private func changed() {
        revision &+= 1
        NotificationCenter.default.post(name: .chrisUIPrefsChanged, object: nil)
    }
}

var fontScale: CGFloat { UIConfig.scale * AppFontPrefs.scale }

func appFontFaceName(in family: String, weight: Font.Weight) -> String? {
    let names = UIFont.fontNames(forFamilyName: family)
    guard !names.isEmpty else { return nil }
    let candidates: [String]
    if weight == .medium {
        candidates = ["medium", "semibold", "demibold", "bold", "regular"]
    } else if weight == .semibold || weight == .bold || weight == .heavy || weight == .black {
        candidates = ["semibold", "demibold", "bold", "heavy", "black", "medium", "regular"]
    } else if weight == .light || weight == .thin || weight == .ultraLight {
        candidates = ["light", "thin", "ultralight", "regular", "book"]
    } else {
        candidates = ["regular", "book", "roman", "text", "medium"]
    }
    for needle in candidates {
        if let match = names.first(where: { $0.lowercased().contains(needle) }) {
            return match
        }
    }
    return names.first
}

func pfName(_ weight: Font.Weight) -> String? {
    let selected = AppFontPrefs.family
    if !selected.isEmpty,
       let name = appFontFaceName(in: selected, weight: weight),
       UIFont(name: name, size: 12) != nil {
        return name
    }
    guard !AppTypography.usesWesternSystemFace else { return nil }

    var want = "PingFangSC-Regular"
    if weight == .medium {
        want = "PingFangSC-Medium"
    } else if weight == .semibold || weight == .bold || weight == .heavy || weight == .black {
        want = "PingFangSC-Semibold"
    } else if weight == .light || weight == .thin || weight == .ultraLight {
        want = "PingFangSC-Light"
    }
    if UIFont(name: want, size: 12) != nil { return want }
    for family in UIFont.familyNames where family.lowercased().contains("pingfang") {
        let names = UIFont.fontNames(forFamilyName: family)
        if names.contains(want) { return want }
        if let fallback = names.first { return fallback }
    }
    return nil
}

func pf(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {

    pfExact(max(9, (size * fontScale * CareMode.scale).rounded()), weight)
}

func pfStyled(_ size: CGFloat,
              _ weight: Font.Weight = .regular,
              design: Font.Design = .default) -> Font {
    let scaled = max(9, (size * fontScale * CareMode.scale).rounded())
    if !AppFontPrefs.family.isEmpty,
       let name = pfName(weight),
       let font = UIFont(name: name, size: scaled) {
        return Font(font)
    }
    return .system(size: scaled, weight: weight, design: design)
}

func pfStyled(size: CGFloat,
              weight: Font.Weight = .regular,
              design: Font.Design = .default) -> Font {
    pfStyled(size, weight, design: design)
}

func pfUIFont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> UIFont {
    let scaled = max(9, (size * fontScale * CareMode.scale).rounded())
    if let name = pfName(weight), let font = UIFont(name: name, size: scaled) {
        return font
    }
    let uiWeight: UIFont.Weight
    if weight == .medium {
        uiWeight = .medium
    } else if weight == .semibold {
        uiWeight = .semibold
    } else if weight == .bold || weight == .heavy || weight == .black {
        uiWeight = .bold
    } else if weight == .light || weight == .thin || weight == .ultraLight {
        uiWeight = .light
    } else {
        uiWeight = .regular
    }
    return .systemFont(ofSize: scaled, weight: uiWeight)
}

func systemTextFont(_ size: CGFloat,
                    _ weight: Font.Weight = .regular,
                    relativeTo style: UIFont.TextStyle = .body) -> Font {
    let preferred = max(11, size * fontScale * CareMode.scale)
    let scaled = UIFontMetrics(forTextStyle: style).scaledValue(for: preferred)
    if !AppFontPrefs.family.isEmpty,
       let name = pfName(weight),
       let font = UIFont(name: name, size: scaled.rounded()) {
        return Font(font)
    }
    return .system(size: scaled.rounded(), weight: weight)
}

enum NicknameRole {
    case conversation
    case sender
    case contact
    case identity
    case profile
    case profileHero
    case moment
    case participant
}

enum NicknameTypography {
    static func font(_ role: NicknameRole) -> Font {
        let spec = specification(role)
        return systemTextFont(spec.size, spec.weight, relativeTo: spec.style)
    }

    static func uiFont(_ role: NicknameRole) -> UIFont {
        let spec = specification(role)
        let preferred = spec.size * CareMode.scale
        let metrics = UIFontMetrics(forTextStyle: spec.style)
        let maximum = preferred * 1.35
        if !AppFontPrefs.family.isEmpty,
           let name = pfName(spec.weight),
           let base = UIFont(name: name, size: preferred) {
            return metrics.scaledFont(for: base, maximumPointSize: maximum)
        }
        return metrics.scaledFont(
            for: .systemFont(ofSize: preferred, weight: uiWeight(spec.weight)),
            maximumPointSize: maximum
        )
    }

    static func tracking(_ role: NicknameRole) -> CGFloat {
        switch role {
        case .profile: return -0.28
        case .profileHero: return -0.36
        case .conversation, .contact, .identity, .moment: return -0.12
        case .sender, .participant: return -0.04
        }
    }

    private static func specification(
        _ role: NicknameRole
    ) -> (size: CGFloat, weight: Font.Weight, style: UIFont.TextStyle) {
        switch role {
        case .conversation:
            return (17, .semibold, .headline)
        case .sender:
            return (12.5, .semibold, .caption1)
        case .contact:
            return (17, .regular, .body)
        case .identity:
            return (17, .semibold, .headline)
        case .profile:
            return (20, .semibold, .title2)
        case .profileHero:
            return (23, .semibold, .title2)
        case .moment:
            return (16, .semibold, .headline)
        case .participant:
            return (13.5, .semibold, .subheadline)
        }
    }

    private static func uiWeight(_ weight: Font.Weight) -> UIFont.Weight {
        if weight == .medium { return .medium }
        if weight == .semibold { return .semibold }
        if weight == .bold || weight == .heavy || weight == .black { return .bold }
        if weight == .light || weight == .thin || weight == .ultraLight { return .light }
        return .regular
    }
}

extension View {
    func nicknameStyle(_ role: NicknameRole) -> some View {
        font(NicknameTypography.font(role))
            .tracking(NicknameTypography.tracking(role))
    }
}

enum CareMode {
    static var on: Bool { UserDefaults.standard.bool(forKey: "chris.careMode") }
    static var scale: CGFloat { on ? 1.18 : 1.0 }
    static func set(_ v: Bool) {
        UserDefaults.standard.set(v, forKey: "chris.careMode")
        NotificationCenter.default.post(name: .chrisUIPrefsChanged, object: nil)
    }

    static var speakText: Bool { UserDefaults.standard.bool(forKey: "chris.careSpeak") }
    static func setSpeak(_ v: Bool) {
        UserDefaults.standard.set(v, forKey: "chris.careSpeak")
        NotificationCenter.default.post(name: .chrisUIPrefsChanged, object: nil)
    }
}

func pfExact(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    if let name = pfName(weight), UIFont(name: name, size: size) != nil {

        return .custom(name, fixedSize: size)
    }
    return .system(size: size, weight: weight)
}

func pfMoney(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
    let s = max(9, (size * fontScale).rounded())

    let din = s >= 20 ? ["AvenirNext-Bold", "AvenirNext-DemiBold", "DINAlternate-Bold", "DINAlternate"]
                      : ["AvenirNext-Medium", "AvenirNext-Regular", "DINAlternate", "DINAlternate-Bold"]
    for name in din {
        if let f = UIFont(name: name, size: s) { return Font(f).monospacedDigit() }
    }

    if weight == .medium {
        for name in ["SFProDisplay-Medium", "SF Pro Display", ".SFUI-Display-Medium"] {
            if let f = UIFont(name: name, size: s) { return Font(f).monospacedDigit() }
        }
    }
    return .system(size: s, weight: weight, design: .default).monospacedDigit()
}

private let moneyFmtter: NumberFormatter = {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.locale = Locale(identifier: "en_US_POSIX")
    f.usesGroupingSeparator = true
    f.groupingSeparator = ","
    f.groupingSize = 3
    f.minimumFractionDigits = 2
    f.maximumFractionDigits = 2
    return f
}()

func jsonMoneyAmount(_ json: String, keys: [String]) -> Double? {
    guard let data = json.data(using: .utf8),
          let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        return nil
    }
    for key in keys {
        let value: Double?
        if let n = object[key] as? NSNumber { value = n.doubleValue }
        else if let n = object[key] as? Double { value = n }
        else if let n = object[key] as? Int { value = Double(n) }
        else if let s = object[key] as? String { value = Double(s) }
        else { value = nil }
        if let value, value.isFinite, value > 0 { return value }
    }
    return nil
}

func moneyFmt(_ v: Double) -> String {
    let n = v.isFinite ? v : 0
    return moneyFmtter.string(from: NSNumber(value: n)) ?? String(format: "%.2f", n)
}

func moneySymbolFont(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
    .system(size: size, weight: weight, design: .default)
}

func moneyText(_ text: String, size: CGFloat, curSize: CGFloat = 0, topAlign: Bool = false,
               weight: Font.Weight = .medium, exact: Bool = false) -> Text {
    let f: (CGFloat) -> Font = { s in exact ? pfMoneyExact(s, weight) : pfMoney(s, weight) }
    guard let r = text.range(of: "¥") else {
        return Text(text).font(f(size))
    }
    let prefix = String(text[text.startIndex..<r.lowerBound])
    let rest = String(text[r.upperBound...])

    let curFont = moneySymbolFont(curSize > 0 ? curSize : size, weight)
    var out = Text(prefix).font(f(size))
    var cur = Text("¥").font(curFont)

    if topAlign, curSize > 0, curSize < size {
        cur = cur.baselineOffset((size - curSize) * 0.72)
    }
    out = out + cur
    return out + Text(rest).font(f(size))
}

func pfMoneyExact(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
    let din = size >= 20 ? ["AvenirNext-Bold", "AvenirNext-DemiBold", "DINAlternate-Bold", "DINAlternate"]
                         : ["AvenirNext-Medium", "AvenirNext-Regular", "DINAlternate", "DINAlternate-Bold"]
    for name in din {
        if let f = UIFont(name: name, size: size) { return Font(f).monospacedDigit() }
    }
    if weight == .medium {
        for name in ["SFProDisplay-Medium", "SF Pro Display", ".SFUI-Display-Medium"] {
            if let f = UIFont(name: name, size: size) { return Font(f).monospacedDigit() }
        }
    }
    return .system(size: size, weight: weight, design: .default).monospacedDigit()
}

struct MoneyLabel: View {
    let text: String
    let size: CGFloat
    var curSize: CGFloat = 0
    var topAlign: Bool = false
    var color: Color = C.label
    var weight: Font.Weight = .medium

    var exact: Bool = false

    var body: some View {
        let parts = text.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        let head = String(parts.first ?? "")
        let tail = parts.count > 1 ? String(parts[1]) : ""
        return HStack(alignment: .firstTextBaseline, spacing: 0) {
            moneyText(head, size: size, curSize: curSize, topAlign: topAlign, weight: weight, exact: exact)
                .foregroundColor(color)
            if !tail.isEmpty || text.contains(".") {
                Rectangle()
                    .fill(color)
                    .frame(width: size * 0.16, height: size * 0.16)
                    .padding(.horizontal, size * 0.04)
            }
            if !tail.isEmpty {
                Text(tail).font(exact ? pfMoneyExact(size, weight) : pfMoney(size, weight))
                    .foregroundColor(color)
            }
        }
        .monospacedDigit()
    }
}

enum AppIconImage {
    static var image: UIImage? {
        for name in ["AppIcon60x60@3x", "AppIcon60x60@2x", "AppIcon60x60"] {
            if let p = Bundle.main.path(forResource: name, ofType: "png"), let img = UIImage(contentsOfFile: p) {
                return img
            }
        }
        return UIImage(named: "AppIcon60x60")
    }
}

@MainActor
final class ScrollGate {
    static let shared = ScrollGate()
    private(set) var busy = false
    private var release: Task<Void, Never>?

    func touch() {
        busy = true
        release?.cancel()
        release = Task { @MainActor in

            try? await Task.sleep(nanoseconds: 120_000_000)
            if Task.isCancelled { return }
            busy = false
        }
    }

    func setScrolling(_ scrolling: Bool) {
        release?.cancel()
        release = nil
        if scrolling {
            busy = true
            return
        }
        release = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 120_000_000)
            if Task.isCancelled { return }
            busy = false
        }
    }

    func waitUntilIdle() async {
        var waited = 0
        while busy && waited < 5 {
            try? await Task.sleep(nanoseconds: 100_000_000)
            waited += 1
        }
    }
}

enum ImageCacheKey {
    static func stablePath(_ path: String) -> String {
        let value = path.trimmingCharacters(in: .whitespacesAndNewlines)
        var normalized = value
        if let url = URL(string: value),
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            let mediaPath = url.path
            for marker in ["/uploads/", "/emoji/", "/hls/"] {
                if let range = mediaPath.range(of: marker) {
                    normalized = String(mediaPath[range.lowerBound...])
                    break
                }
            }
        }
        guard let cut = normalized.firstIndex(where: { $0 == "?" || $0 == "#" }) else {
            return normalized
        }
        return String(normalized[..<cut])
    }

    static func avatar(_ path: String) -> String {
        stablePath(path) + "#150"
    }
}

final class ImageStore {
    static let shared = ImageStore()
    private var cache: [String: UIImage] = [:]
    /* Avatars are visible in nearly every list and must not compete with
       full-size photos in the general image cache.  A small pinned store
       prevents list reuse from flashing the person placeholder. */
    private var avatarCache: [String: UIImage] = [:]

    private var bytes = 0
    private var avatarBytes = 0

    private let memoryCap = 64 * 1024 * 1024
    private let lock = NSLock()
    private var memoryObserver: NSObjectProtocol?
    private var prefetchInFlight = Set<String>()
    private var imageTasks: [String: Task<UIImage?, Never>] = [:]

    private init() {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
        let d = base?.appendingPathComponent("imgcache", isDirectory: true)
        if let d {
            try? FileManager.default.createDirectory(
                at: d,
                withIntermediateDirectories: true
            )
        }
        diskDir = d
        memoryObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didReceiveMemoryWarningNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.trimForMemoryPressure()
        }
    }

    deinit {
        if let memoryObserver {
            NotificationCenter.default.removeObserver(memoryObserver)
        }
    }

    private func imageCost(_ image: UIImage) -> Int {
        DecodedImageCost.bytes(
            bytesPerRow: image.cgImage?.bytesPerRow ?? 0,
            height: image.cgImage?.height ?? 0,
            pointWidth: Double(image.size.width),
            pointHeight: Double(image.size.height),
            scale: Double(image.scale)
        )
    }

    func get(_ key: String) -> UIImage? {
        lock.lock(); defer { lock.unlock() }
        return avatarCache[key] ?? cache[key]
    }
    func getWallpaper(_ path: String) -> UIImage? {
        let stable = ImageCacheKey.stablePath(path)
        lock.lock(); defer { lock.unlock() }
        if let exact = cache[stable] ?? cache[path] {
            return exact
        }
        let prefix = stable + "#"
        var best: UIImage?
        var bestArea: CGFloat = 0
        for (key, image) in cache where key.hasPrefix(prefix) {
            let area = image.size.width * image.size.height
            if area > bestArea {
                best = image
                bestArea = area
            }
        }
        return best
    }

    func getBestAvailable(_ path: String) -> UIImage? {
        let stable = ImageCacheKey.stablePath(path)
        lock.lock(); defer { lock.unlock() }
        if let exact = cache[stable] ?? cache[path] ?? avatarCache[stable] {
            return exact
        }
        let prefix = stable + "#"
        var best: UIImage?
        var bestArea: CGFloat = 0
        func consider(_ image: UIImage) {
            let area = image.size.width * image.size.height
            if area > bestArea {
                best = image
                bestArea = area
            }
        }
        for (key, image) in cache where key.hasPrefix(prefix) {
            consider(image)
        }
        for (key, image) in avatarCache where key.hasPrefix(prefix) {
            consider(image)
        }
        return best
    }
    func put(_ key: String, _ img: UIImage) {
        lock.lock(); defer { lock.unlock() }
        if cache[key] != nil { return }
        cache[key] = img
        bytes += imageCost(img)

        while bytes > memoryCap, cache.count > 8 {
            let first = cache.keys.first!
            if let old = cache[first] { bytes -= imageCost(old) }
            cache.removeValue(forKey: first)
        }
    }

    func putAvatar(_ key: String, _ img: UIImage) {
        guard !key.isEmpty else { return }
        lock.lock(); defer { lock.unlock() }
        if avatarCache[key] != nil { return }
        avatarCache[key] = img
        avatarBytes += imageCost(img)
        while avatarBytes > 24 * 1024 * 1024, avatarCache.count > 16 {
            let first = avatarCache.keys.first!
            if let old = avatarCache.removeValue(forKey: first) {
                avatarBytes -= imageCost(old)
            }
        }
    }

    /// Retina 图片必须按解码后的 backing store 计费。收到系统内存警告时
    /// 优先释放普通图片，保留一小部分头像，避免所有页面同时重新解码。
    func trimForMemoryPressure() {
        lock.lock()
        cache.removeAll(keepingCapacity: false)
        bytes = 0
        while avatarBytes > 12 * 1024 * 1024, avatarCache.count > 8 {
            let first = avatarCache.keys.first!
            if let old = avatarCache.removeValue(forKey: first) {
                avatarBytes -= imageCost(old)
            }
        }
        lock.unlock()
        RichBodyCache.trimForMemoryPressure()
        SVG.trimForMemoryPressure()
        URLCache.shared.removeAllCachedResponses()
    }

    /// Warm the first screen of avatars from the existing disk cache before
    /// the contact list appears. This never performs network I/O and leaves
    /// rows without a cached image on the normal RemoteImage loading path.
    func prefetchAvatars(_ paths: [String],
                         maxSide: CGFloat = 120,
                         limit: Int = 64) {
        guard limit > 0 else { return }
        var seen = Set<String>()
        let keys = paths.compactMap { path -> String? in
            let stable = ImageCacheKey.stablePath(path)
            guard !stable.isEmpty, seen.insert(stable).inserted else { return nil }
            return stable
        }.prefix(limit)
        guard !keys.isEmpty else { return }

        Task.detached(priority: .utility) { [keys = Array(keys)] in
            for key in keys {
                if ImageStore.shared.get(key) != nil { continue }
                guard let data = ImageStore.shared.diskRead(key),
                      let image = RemoteImage.downsampled(data, maxSide: maxSide)
                else { continue }
                ImageStore.shared.putAvatar(key, image)
            }
        }
    }

    /// One shared loader for preheated rows, incoming bubbles and gallery
    /// tiles. It paints from memory/disk first, otherwise downloads once and
    /// fans the decoded image out to every waiting cell.
    func loadImage(_ path: String, maxSide: CGFloat = 720) async -> UIImage? {
        if path.hasPrefix("data:") {
            let stable = ImageCacheKey.stablePath(path)
            if let hit = get(stable) { return hit }
            guard let comma = path.firstIndex(of: ",") else { return nil }
            let payload = String(path[path.index(after: comma)...])
                .split(separator: "#", maxSplits: 1,
                       omittingEmptySubsequences: false).first.map(String.init) ?? ""
            guard let data = Data(
                base64Encoded: payload,
                options: .ignoreUnknownCharacters
            ) else { return nil }
            let image = await Task.detached(priority: .userInitiated) {
                RemoteImage.downsampled(data, maxSide: maxSide)
            }.value
            if let image { put(stable, image) }
            return image
        }
        let stable = ImageCacheKey.stablePath(path)
        guard !stable.isEmpty else { return nil }
        if let hit = getBestAvailable(path) { return hit }
        lock.lock()
        if let existing = imageTasks[stable] {
            lock.unlock()
            return await existing.value
        }
        let task = Task.detached(priority: .userInitiated) { [weak self] () -> UIImage? in
            guard let self else { return nil }
            if let hit = self.getBestAvailable(path) { return hit }
            let cachedData = self.diskRead(stable) ?? LocalStore.read(stable)
            if let cachedData,
               let image = RemoteImage.downsampled(cachedData, maxSide: maxSide) {
                self.put(stable, image)
                return image
            }
            guard !Task.isCancelled,
                  let url = API.shared.assetURL(path),
                  let remote = try? await API.shared.imageData(url),
                  !Task.isCancelled,
                  let image = RemoteImage.downsampled(remote, maxSide: maxSide)
            else { return nil }
            self.put(stable, image)
            if let display = image.resizedJPEG(maxSide: 720, quality: 0.82) {
                self.diskWrite(stable, display)
                LocalStore.keep(stable, data: display)
            }
            if let thumbData = image.resizedJPEG(maxSide: 360, quality: 0.72),
               let thumb = UIImage(data: thumbData) {
                self.put(stable + "#chat-thumb", thumb)
                self.diskWrite(stable + "#chat-thumb", thumbData)
            }
            return image
        }
        imageTasks[stable] = task
        lock.unlock()
        let image = await task.value
        lock.lock()
        imageTasks.removeValue(forKey: stable)
        lock.unlock()
        return image
    }

    func prefetchImage(_ path: String, maxSide: CGFloat = 720) {
        guard !path.hasPrefix("data:") else { return }
        let stable = ImageCacheKey.stablePath(path)
        guard !stable.isEmpty, getBestAvailable(path) == nil else { return }
        lock.lock()
        guard !prefetchInFlight.contains(stable),
              imageTasks[stable] == nil,
              prefetchInFlight.count < 6 else {
            lock.unlock()
            return
        }
        prefetchInFlight.insert(stable)
        lock.unlock()
        Task.detached(priority: .utility) { [weak self] in
            _ = await self?.loadImage(path, maxSide: maxSide)
            guard let self else { return }
            self.lock.lock()
            self.prefetchInFlight.remove(stable)
            self.lock.unlock()
        }
    }

    func clear() {
        lock.lock(); defer { lock.unlock() }
        let pending = Array(imageTasks.values)
        imageTasks.removeAll()
        prefetchInFlight.removeAll()
        cache.removeAll(keepingCapacity: false)
        avatarCache.removeAll(keepingCapacity: false)
        pending.forEach { $0.cancel() }
        bytes = 0
        avatarBytes = 0
        if let d = diskDir {
            try? FileManager.default.removeItem(at: d)
            try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        }
    }

    var diskUsage: Int {
        guard let d = diskDir else { return 0 }
        var total = 0
        if let files = FileManager.default.enumerator(at: d,
                                                       includingPropertiesForKeys: [.fileSizeKey]) {
            for case let f as URL in files {
                if let n = try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                    total += n
                }
            }
        }
        return total
    }

    private let diskDir: URL?

    func diskFile(_ key: String) -> URL? {
        guard let dir = diskDir, !key.isEmpty else { return nil }
        var h: UInt64 = 0xcbf29ce484222325
        for b in key.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }
        return dir.appendingPathComponent(String(format: "%016llx", h) + ".img")
    }

    func diskRead(_ key: String) -> Data? {
        guard let f = diskFile(key) else { return nil }
        return try? Data(contentsOf: f, options: .mappedIfSafe)
    }

    func diskWrite(_ key: String, _ data: Data) {
        guard let f = diskFile(key), !data.isEmpty else { return }
        try? data.write(to: f, options: .atomic)

        guard let dir = diskDir else { return }
        let list = (try? FileManager.default.contentsOfDirectory(at: dir,
                    includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        if list.count > 600 {
            let sorted = list.sorted {
                let a = (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let b = (try? $1.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return a < b
            }
            for f2 in sorted.prefix(200) { try? FileManager.default.removeItem(at: f2) }
        }
    }

    func diskBytes() -> Int {
        guard let dir = diskDir else { return 0 }
        let list = (try? FileManager.default.contentsOfDirectory(at: dir,
                    includingPropertiesForKeys: [.fileSizeKey])) ?? []
        return list.reduce(0) { sum, u in
            sum + ((try? u.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        }
    }
}

func cacheUploadedImage(_ image: UIImage, path: String, maxSide: CGFloat = 640) async {
    guard !path.isEmpty else { return }
    let preparedPair = await Task.detached(priority: .userInitiated) { () -> (Data, UIImage)? in
        guard let data = image.resizedJPEG(maxSide: maxSide, quality: 0.88),
              let prepared = RemoteImage.downsampled(data, maxSide: maxSide) else {
            return nil
        }
        return (data, prepared)
    }.value
    guard let (data, prepared) = preparedPair else {
        ImageStore.shared.put(path, image)
        return
    }
    ImageStore.shared.put(path, prepared)
    ImageStore.shared.diskWrite(path, data)
}

func stageLocalImagePreview(_ image: UIImage,
                            prefix: String,
                            maxSide: CGFloat = 1920) -> String {
    let path = prefix + "-" + UUID().uuidString
    ImageStore.shared.put(path, image)
    Task.detached(priority: .utility) {
        if let data = image.resizedJPEG(maxSide: maxSide, quality: 0.9) {
            ImageStore.shared.diskWrite(path, data)
        }
    }
    return path
}

/// Avatar selection commits to private application storage before any upload
/// starts, so a process kill, cache eviction or offline launch keeps the exact
/// selected image available for display and retry.
func stageLocalAvatarPreview(_ image: UIImage) -> String {
    let path = "local-avatar-" + UUID().uuidString
    ImageStore.shared.put(path, image)
    if let data = image.resizedJPEG(maxSide: 1024, quality: 0.86) {
        LocalStore.keep(path, data: data)
        ImageStore.shared.diskWrite(path, data)
    }
    return path
}

func chatWallpaperDecodeSide() -> CGFloat {
    let bounds = UIScreen.main.bounds
    let native = max(bounds.width, bounds.height) * UIScreen.main.scale
    return min(3200, max(2400, ceil(native)))
}

func chatWallpaperPreviewSide() -> CGFloat {
    let native = max(UIScreen.main.bounds.width, UIScreen.main.bounds.height)
        * UIScreen.main.scale
    return min(1600, max(960, ceil(native)))
}

enum MomentVideoResolver {
    static func url(for rawPath: String) -> URL? {
        let path = rawPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty else { return nil }
        if path.hasPrefix("file://"), let url = URL(string: path) {
            return url
        }
        if path.hasPrefix("/"),
           FileManager.default.fileExists(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        if let local = LocalStore.localURL(path),
           FileManager.default.fileExists(atPath: local.path) {
            return local
        }
        return API.shared.assetURL(path)
    }
}

enum MomentSemanticColor {
    static var authorName: Color {
        Color.dyn(0x285E86, 0x8CC7FF)
    }

    static var likeName: Color {
        Color.dyn(0x2F6F63, 0x7ADCC8)
    }

    static var authorNameUI: UIColor {
        UIColor(authorName)
    }

    static var likeNameUI: UIColor {
        UIColor(likeName)
    }
}

struct RemoteImage: View {
    let path: String
    var cacheKey: String? = nil
    var icon: String = "photo"
    var mode: ContentMode = .fill

    var template: Bool = false

    var maxSide: CGFloat = 1600
    var placeholder: Color? = nil
    var usesWallpaperCache: Bool = false

    var onLoaded: ((UIImage) -> Void)? = nil

    @State private var image: UIImage?
    @State private var loadedPath = ""

    init(path: String,
         cacheKey: String? = nil,
         icon: String = "photo",
         mode: ContentMode = .fill,
         template: Bool = false,
         maxSide: CGFloat = 1600,
         placeholder: Color? = nil,
         usesWallpaperCache: Bool = false,
         onLoaded: ((UIImage) -> Void)? = nil) {
        self.path = path
        self.cacheKey = cacheKey
        self.icon = icon
        self.mode = mode
        self.template = template
        self.maxSide = maxSide
        self.placeholder = placeholder
        self.usesWallpaperCache = usesWallpaperCache
        self.onLoaded = onLoaded
        let identity = Self.cacheIdentity(path: path, cacheKey: cacheKey)
        let exact = Self.cachedImage(path: identity, maxSide: maxSide)
            ?? (usesWallpaperCache
                ? ChatWallpaperMemoryCache.shared.get(identity)
                : nil)
        let fallback = exact ?? ImageStore.shared.getBestAvailable(identity)
        _image = State(initialValue: fallback)
        _loadedPath = State(initialValue: exact == nil ? "" : identity)
    }

    var body: some View {
        GeometryReader { geo in
            Group {
                if let image = image {
                    Image(uiImage: image)
                        .renderingMode(template ? .template : .original)
                        .resizable()
                        .aspectRatio(contentMode: mode)
                } else {
                    ZStack {
                        if let placeholder {
                            placeholder
                        } else {
                            Color.dyn(0xE9E9E9, 0x2C2C2E)
                            Image(systemName: icon)
                                .font(pf(max(
                                    10,
                                    min(geo.size.width, geo.size.height) * 0.40
                                )))
                                .foregroundColor(
                                    Color.dyn(0xC4C4C4, 0x636366)
                                )
                        }
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .task(id: Self.cacheIdentity(path: path, cacheKey: cacheKey)) {
            let identity = Self.cacheIdentity(path: path, cacheKey: cacheKey)
            if loadedPath == identity { return }
            if let cached = Self.cachedImage(path: identity, maxSide: maxSide) {
                if usesWallpaperCache {
                    ChatWallpaperMemoryCache.shared.put(identity, cached)
                }
                image = cached
                loadedPath = identity
                onLoaded?(cached)
                return
            }
            await load()
        }
    }

    private static func cachedImage(path: String, maxSide: CGFloat) -> UIImage? {
        guard !path.isEmpty else { return nil }
        let side = max(64, maxSide)
        let key = path + "#" + String(Int(side))
        return ImageStore.shared.get(key) ?? ImageStore.shared.get(path)
    }

    private static func cacheIdentity(path: String, cacheKey: String?) -> String {
        let key = cacheKey?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return ImageCacheKey.stablePath(key.isEmpty ? path : key)
    }

    private func load() async {
        if path.isEmpty { return }
        let requestedPath = path
        let requestedKey = Self.cacheIdentity(path: path, cacheKey: cacheKey)
        let side = max(64, maxSide)
        let memoryKey = requestedKey + "#" + String(Int(side))

        if let hit = ImageStore.shared.get(memoryKey) {
            guard !Task.isCancelled,
                  Self.cacheIdentity(path: path, cacheKey: cacheKey) == requestedKey else { return }
            if usesWallpaperCache {
                ChatWallpaperMemoryCache.shared.put(requestedKey, hit)
            }
            image = hit
            if icon == "person.fill" {
                ImageStore.shared.putAvatar(memoryKey, hit)
            }
            loadedPath = requestedKey
            onLoaded?(hit)
            return
        }
        if let direct = ImageStore.shared.get(requestedKey) {
            guard !Task.isCancelled,
                  Self.cacheIdentity(path: path, cacheKey: cacheKey) == requestedKey else { return }
            if usesWallpaperCache {
                ChatWallpaperMemoryCache.shared.put(requestedKey, direct)
            }
            image = direct
            if icon == "person.fill" {
                ImageStore.shared.putAvatar(memoryKey, direct)
            }
            loadedPath = requestedKey
            onLoaded?(direct)
            return
        }

        let stableRequestedKey = ImageCacheKey.stablePath(requestedKey)
        let diskBytes: Data? = await Task.detached(priority: .userInitiated) { () -> Data? in
            ImageStore.shared.diskRead(stableRequestedKey)
                ?? LocalStore.read(stableRequestedKey)
        }.value
        guard !Task.isCancelled,
              Self.cacheIdentity(path: path, cacheKey: cacheKey) == requestedKey else { return }
        if let diskBytes = diskBytes {
            // Large cached covers and photos should paint a lightweight preview
            // while the full-size decode finishes on a detached task.
            if image == nil, side >= 1200 {
                let previewSide = min(side, 720)
                let previewKey = requestedKey + "#preview-720"
                let previewImg: UIImage? = await Task.detached(
                    priority: .userInitiated
                ) { () -> UIImage? in
                    RemoteImage.downsampled(
                        diskBytes,
                        maxSide: previewSide
                    )
                }.value
                guard !Task.isCancelled,
                      Self.cacheIdentity(
                        path: path,
                        cacheKey: cacheKey
                      ) == requestedKey else { return }
                if let previewImg {
                    ImageStore.shared.put(previewKey, previewImg)
                    image = previewImg
                }
            }
            let diskImg: UIImage? = await Task.detached(priority: .userInitiated) { () -> UIImage? in
                RemoteImage.downsampled(diskBytes, maxSide: side)
            }.value
            guard !Task.isCancelled,
                  Self.cacheIdentity(path: path, cacheKey: cacheKey) == requestedKey else { return }
            if let diskImg = diskImg {
                ImageStore.shared.put(memoryKey, diskImg)
                if usesWallpaperCache {
                    ChatWallpaperMemoryCache.shared.put(requestedKey, diskImg)
                }
                if icon == "person.fill" {
                    ImageStore.shared.putAvatar(memoryKey, diskImg)
                }
                image = diskImg
                loadedPath = requestedKey
                onLoaded?(diskImg)
                return
            }
        }

        let data: Data
        if path.hasPrefix("data:") {
            guard let comma = path.firstIndex(of: ","),
                  let payload = String(path[path.index(after: comma)...])
                    .split(separator: "#", maxSplits: 1,
                           omittingEmptySubsequences: false).first,
                  let d = Data(base64Encoded: String(payload),
                               options: .ignoreUnknownCharacters) else { return }
            data = d
        } else {
            guard let url = API.shared.assetURL(requestedPath) else { return }
            var remote: Data?
            for attempt in 0..<2 {
                do {
                    remote = try await API.shared.imageData(url)
                    break
                } catch {
                    guard attempt == 0 else { return }
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    guard !Task.isCancelled,
                          Self.cacheIdentity(path: path, cacheKey: cacheKey) == requestedKey else { return }
                }
            }
            guard let remote else { return }
            data = remote
        }

        let img = await Task.detached(priority: .userInitiated) {
            RemoteImage.downsampled(data, maxSide: side)
        }.value
        guard !Task.isCancelled,
              Self.cacheIdentity(path: path, cacheKey: cacheKey) == requestedKey,
              let img = img else { return }
        ImageStore.shared.put(memoryKey, img)
        if usesWallpaperCache {
            ChatWallpaperMemoryCache.shared.put(requestedKey, img)
        }
        if icon == "person.fill" {
            ImageStore.shared.putAvatar(memoryKey, img)
        }
        image = img
        loadedPath = requestedKey
        onLoaded?(img)

        Task.detached(priority: .background) {
            ImageStore.shared.diskWrite(ImageCacheKey.stablePath(requestedKey), data)
        }

        if requestedPath.hasPrefix("/uploads/") || requestedPath.hasPrefix("/emoji/") {
            Task.detached(priority: .background) { LocalStore.keep(requestedPath, data: data) }
        }
    }

    static func downsampled(_ data: Data, maxSide: CGFloat) -> UIImage? {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil) else {
            return UIImage(data: data)
        }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: maxSide,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceCreateThumbnailWithTransform: true
        ]
        if let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) {
            return UIImage(cgImage: cg)
        }
        return UIImage(data: data)
    }
}

struct Avatar: View {
    let path: String
    var size: CGFloat = 48
    var radius: CGFloat = 6
    var circle = false
    var group = false
    var fallbackIcon = "person.fill"
    var fallbackName = ""

    var level: Int = 0
    var sphere = false
    var sphereIntensity: CGFloat = 1

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Group {
            if Avatar.isEyesBot(path) {

                JarvisEyesAvatar(size: size * 0.86)
                    .frame(width: size, height: size)
                    .background(shape.fill(Color.white))
            } else if path.isEmpty {
                placeholderAvatar
            } else {
                RemoteImage(path: path,
                            cacheKey: ImageCacheKey.stablePath(path),
                            icon: fallbackIcon,
                            maxSide: max(96, size * 3))
                    .id(ImageCacheKey.stablePath(path))
                    .frame(width: size, height: size)
                    .clipShape(shape)
                    .saturation(1.045)
                    .brightness(0.010)
                    .contrast(1.012)
            }
        }

        .overlay {
            AvatarSystemEdge(shape: shape)
                .allowsHitTesting(false)
        }
        .overlay {
            if group || sphere {
                AvatarSphereFinish(
                    shape: shape,
                    intensity: sphereIntensity
                )
                    .allowsHitTesting(false)
            }
        }
        .overlay {
            if level >= 4, size >= 56, GrowthFlags.avatarFrame != false {
                QQAvatarFrame(
                    level: level,
                    size: size,
                    circle: circle || UIConfig.avatarCircle,
                    radius: radius
                )
            }
        }
    }

    static func isEyesBot(_ p: String) -> Bool {
        p.contains("bot-ai-eyes")
    }

    private var shape: AnyShape {
        if circle || UIConfig.avatarCircle { return AnyShape(Circle()) }
        return AnyShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    private var monogram: String {
        let value = fallbackName.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
        guard !value.isEmpty else { return "" }
        let words = value.split(whereSeparator: \.isWhitespace)
        if words.count > 1 {
            return words.prefix(2).compactMap {
                $0.first.map { String($0) }
            }.joined().uppercased()
        }
        return String(value.prefix(1)).uppercased()
    }

    private var placeholderColors: [Color] {
        if group {
            return [Color(hex: 0x5BBE69), Color(hex: 0x238B52)]
        }
        let palettes: [[Color]] = [
            [Color(hex: 0x6787B8), Color(hex: 0x3D5C8C)],
            [Color(hex: 0x8A78B8), Color(hex: 0x5E4B91)],
            [Color(hex: 0x4D9D9B), Color(hex: 0x287470)],
            [Color(hex: 0xC98A56), Color(hex: 0x9A5B31)],
            [Color(hex: 0xB96F83), Color(hex: 0x88445A)],
            [Color(hex: 0x777F91), Color(hex: 0x4D5668)]
        ]
        let seed = fallbackName.unicodeScalars.reduce(0) {
            ($0 &+ Int($1.value)) & 0x7fffffff
        }
        return palettes[seed % palettes.count]
    }

    private var placeholderAvatar: some View {
        let colors = placeholderColors
        return ZStack {
            shape.fill(
                LinearGradient(
                    colors: colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            shape.fill(
                RadialGradient(
                    colors: [
                        Color.white.opacity(scheme == .dark ? 0.14 : 0.24),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: max(1, size * 0.72)
                )
            )
            shape.fill(
                LinearGradient(
                    colors: [
                        .clear,
                        Color.black.opacity(scheme == .dark ? 0.20 : 0.08)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            if group {
                Image(systemName: "person.3.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: size * 0.52, height: size * 0.52)
                    .foregroundStyle(.white.opacity(0.94))
                    .shadow(color: .black.opacity(0.16), radius: 1, y: 0.5)
            } else if !monogram.isEmpty {
                Text(monogram)
                    .font(.system(
                        size: size * (monogram.count > 1 ? 0.34 : 0.40),
                        weight: .semibold,
                        design: .rounded
                    ))
                    .foregroundStyle(.white.opacity(0.96))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .shadow(color: .black.opacity(0.18), radius: 1, y: 0.5)
            } else {
                Image(systemName: fallbackIcon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: size * 0.48, height: size * 0.48)
                    .foregroundStyle(.white.opacity(0.88))
                    .offset(y: size * 0.025)
            }
        }
        .frame(width: size, height: size)
        .clipShape(shape)
    }
}

enum AvatarImageTone {
    private static let context = CIContext(options: [
        .cacheIntermediates: false,
        .useSoftwareRenderer: false
    ])

    static func enhanced(_ image: UIImage) -> UIImage {
        guard let input = CIImage(image: image),
              let filter = CIFilter(name: "CIColorControls") else {
            return image
        }
        filter.setValue(input, forKey: kCIInputImageKey)
        filter.setValue(1.045, forKey: kCIInputSaturationKey)
        filter.setValue(0.010, forKey: kCIInputBrightnessKey)
        filter.setValue(1.012, forKey: kCIInputContrastKey)
        guard let output = filter.outputImage,
              let cg = context.createCGImage(output, from: input.extent)
        else {
            return image
        }
        return UIImage(
            cgImage: cg,
            scale: image.scale,
            orientation: image.imageOrientation
        )
    }
}

private struct AvatarSystemEdge: View {
    let shape: AnyShape
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        shape.stroke(
            LinearGradient(
                colors: scheme == .dark
                    ? [
                        Color.white.opacity(0.18),
                        Color.white.opacity(0.035),
                        Color.black.opacity(0.32)
                    ]
                    : [
                        Color.white.opacity(0.62),
                        Color.black.opacity(0.015),
                        Color.black.opacity(0.13)
                    ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            lineWidth: 0.65
        )
    }
}

struct AvatarSphereFinish: View {
    let shape: AnyShape
    var intensity: CGFloat = 1
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let gain = max(0, min(1.8, intensity))
            let compactScale: Double = side <= 52 ? 0.68 : (side < 64 ? 0.82 : 1)
            let light: (Double) -> Double = { value in
                min(0.58, value * Double(gain) * compactScale)
            }
            let shade: (Double) -> Double = { value in
                min(0.42, value * Double(gain) * compactScale)
            }
            ZStack {
                shape.fill(
                    RadialGradient(
                        stops: [
                            .init(
                                color: Color.white.opacity(light(
                                    scheme == .dark ? 0.22 : 0.30
                                )),
                                location: 0
                            ),
                            .init(color: Color.white.opacity(light(0.075)),
                                  location: 0.30),
                            .init(color: .clear, location: 0.60),
                            .init(
                                color: Color.black.opacity(shade(
                                    scheme == .dark ? 0.24 : 0.17
                                )),
                                location: 1
                            )
                        ],
                        center: UnitPoint(x: 0.31, y: 0.24),
                        startRadius: 0,
                        endRadius: side * 0.76
                    )
                )
                shape.fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color.white.opacity(light(0.11)),
                                  location: 0),
                            .init(color: .clear, location: 0.46),
                            .init(color: Color.black.opacity(shade(0.13)),
                                  location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                shape.stroke(
                    LinearGradient(
                        stops: [
                            .init(color: Color.white.opacity(light(
                                scheme == .dark ? 0.30 : 0.48
                            )), location: 0),
                            .init(color: Color.white.opacity(light(0.04)),
                                  location: 0.52),
                            .init(color: Color.black.opacity(shade(
                                scheme == .dark ? 0.26 : 0.14
                            )), location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.8
                )
            }
        }
        .compositingGroup()
    }
}

/// Shared geometry keeps the SwiftUI preview and the native table cell in sync.
/// The latest layout uses individually rounded windows inside the circular
/// group avatar so nine-person groups remain legible at conversation-row size.
enum GroupMosaicGeometry {
    static let previewMemberLimit = 9

    static func previewCount(_ memberCount: Int) -> Int {
        max(1, min(previewMemberLimit, memberCount))
    }

    static func tileGap(for avatarSide: CGFloat) -> CGFloat {
        if avatarSide >= 76 { return 3 }
        if avatarSide >= 60 { return 2.2 }
        return 1.35
    }

    static func tileCornerRadius(
        for frame: CGRect,
        avatarSide: CGFloat,
        count: Int
    ) -> CGFloat {
        guard count > 1 else { return 0 }
        let shortSide = min(frame.width, frame.height)
        let preferred: CGFloat = avatarSide >= 76
            ? 5.2
            : (avatarSide >= 60 ? 4.2 : 2.6)
        return min(preferred, max(1.4, shortSide * 0.16))
    }

    static func overflowFontSize(for avatarSide: CGFloat) -> CGFloat {
        max(7.2, min(12, avatarSide * 0.15))
    }

    static func overflowText(for memberCount: Int) -> String {
        let hidden = max(0, memberCount - (previewMemberLimit - 1))
        guard hidden > 0 else { return "" }
        if hidden >= 1_000_000 { return "999k+" }
        if hidden >= 1_000 {
            let thousands = Double(hidden) / 1_000
            if thousands >= 10 {
                return "\(Int(thousands.rounded()))k+"
            }
            let rounded = (thousands * 10).rounded() / 10
            if rounded == rounded.rounded() {
                return "\(Int(rounded))k"
            }
            return String(format: "%.1fk", rounded)
        }
        if hidden >= 100 { return "99+" }
        return "+\(hidden)"
    }

    static func frames(in bounds: CGRect, count: Int, gap: CGFloat) -> [CGRect] {
        let visibleCount = previewCount(count)
        if usesDiagonalOverlap(visibleCount) {
            return diagonalFrames(in: bounds, count: visibleCount)
        }
        let third = CGFloat(1) / 3
        let boxes: [CGRect]
        switch visibleCount {
        case 1:
            boxes = [CGRect(x: 0, y: 0, width: 1, height: 1)]
        case 4:
            boxes = [
                CGRect(x: 0, y: 0, width: 0.5, height: 0.5),
                CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5),
                CGRect(x: 0, y: 0.5, width: 0.5, height: 0.5),
                CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5)
            ]
        case 5:
            boxes = [
                CGRect(x: 0, y: 0, width: 0.5, height: 0.5),
                CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5),
                CGRect(x: 0, y: 0.5, width: third, height: 0.5),
                CGRect(x: third, y: 0.5, width: third, height: 0.5),
                CGRect(x: third * 2, y: 0.5, width: third, height: 0.5)
            ]
        case 6:
            boxes = (0..<6).map { index in
                CGRect(x: CGFloat(index % 3) * third,
                       y: CGFloat(index / 3) * 0.5,
                       width: third, height: 0.5)
            }
        case 7:
            boxes = [CGRect(x: 0, y: 0, width: 1, height: 0.4)]
                + (0..<6).map { index in
                    CGRect(x: CGFloat(index % 3) * third,
                           y: 0.4 + CGFloat(index / 3) * 0.3,
                           width: third, height: 0.3)
                }
        case 8:
            boxes = [
                CGRect(x: 0, y: 0, width: 0.5, height: 0.4),
                CGRect(x: 0.5, y: 0, width: 0.5, height: 0.4)
            ] + (0..<6).map { index in
                CGRect(x: CGFloat(index % 3) * third,
                       y: 0.4 + CGFloat(index / 3) * 0.3,
                       width: third, height: 0.3)
            }
        default:
            boxes = (0..<9).map { index in
                CGRect(x: CGFloat(index % 3) * third,
                       y: CGFloat(index / 3) * third,
                       width: third, height: third)
            }
        }
        return boxes.map { box in
            let x = bounds.minX + box.minX * bounds.width
                + (box.minX > 0 ? gap / 2 : 0)
            let y = bounds.minY + box.minY * bounds.height
                + (box.minY > 0 ? gap / 2 : 0)
            let right = bounds.minX + box.maxX * bounds.width
                - (box.maxX < 1 ? gap / 2 : 0)
            let bottom = bounds.minY + box.maxY * bounds.height
                - (box.maxY < 1 ? gap / 2 : 0)
            return CGRect(x: x,
                          y: y,
                          width: max(1, right - x),
                          height: max(1, bottom - y))
        }
    }

    static func usesDiagonalOverlap(_ count: Int) -> Bool {
        count == 2 || count == 3
    }

    private static func diagonalFrames(in bounds: CGRect,
                                       count: Int) -> [CGRect] {
        let sideRatio: CGFloat = count == 2 ? 0.62 : 0.53
        let side = min(bounds.width, bounds.height) * sideRatio
        let centers: [CGPoint]
        if count == 2 {
            centers = [
                CGPoint(x: 0.35, y: 0.35),
                CGPoint(x: 0.65, y: 0.65)
            ]
        } else {
            centers = [
                CGPoint(x: 0.29, y: 0.29),
                CGPoint(x: 0.69, y: 0.47),
                CGPoint(x: 0.44, y: 0.73)
            ]
        }
        return centers.map { center in
            CGRect(
                x: bounds.minX + center.x * bounds.width - side / 2,
                y: bounds.minY + center.y * bounds.height - side / 2,
                width: side,
                height: side
            )
        }
    }
}

/// 星群式群头像：没有单独上传群头像时，用前九个成员组成自适应拼图。
/// 群成员信息优先取本地通讯录；本地不全时只对可见会话补拉一次。
struct GroupAvatarMosaic: View {
    let chatId: String
    let memberIds: [String]
    var size: CGFloat = 48
    var radius: CGFloat = 6
    var sphereIntensity: CGFloat = 1

    @EnvironmentObject private var app: AppState
    @State private var fetchedMembers: [User] = []
    @State private var loaded = false
    @State private var loadedMemberKey = ""

    private var shownCount: Int {
        GroupMosaicGeometry.previewCount(memberIds.count)
    }

    private var slots: [User?] {
        memberIds.prefix(shownCount).map { id in
            // AppState.contact(for:) uses the maintained ID index, so large
            // address books no longer rebuild a full dictionary for every row.
            app.contact(for: id)
                ?? fetchedMembers.first(where: { $0.id == id })
        }
    }

    private var shape: AnyShape {
        AnyShape(Circle())
    }

    var body: some View {
        Group {
            if memberIds.isEmpty {
                Avatar(path: "", size: size, radius: radius, group: true)
            } else {
                ZStack(alignment: .topLeading) {
                    ForEach(Array(slots.enumerated()), id: \.offset) { index, user in
                        let box = tileBox(index: index, count: shownCount)
                        let corner = tileCornerRadius(
                            width: box.width,
                            height: box.height,
                            count: shownCount
                        )
                        tile(user,
                             index: index,
                             count: shownCount)
                            .frame(width: box.width, height: box.height)
                            .clipShape(RoundedRectangle(
                                cornerRadius: corner,
                                style: .continuous
                            ))
                            .overlay {
                                if GroupMosaicGeometry
                                    .usesDiagonalOverlap(shownCount) {
                                    RoundedRectangle(
                                        cornerRadius: corner,
                                        style: .continuous
                                    )
                                    .stroke(
                                        Color.dyn(0xE8E8EC, 0x222528),
                                        lineWidth: size >= 60 ? 1.2 : 0.9
                                    )
                                }
                            }
                            .position(x: box.midX, y: box.midY)
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .background(Color.dyn(0xE8E8EC, 0x222528))
        .clipShape(shape)
        .overlay {
            AvatarSystemEdge(shape: shape)
        }
        .overlay {
            AvatarSphereFinish(
                shape: shape,
                intensity: sphereIntensity
            )
        }
        .drawingGroup(opaque: false, colorMode: .nonLinear)
        .task(id: memberIds) {
            await refreshMembers()
        }
    }

    private func refreshMembers(force: Bool = false) async {
        guard !memberIds.isEmpty else { return }
        let memberKey = memberIds.joined(separator: ",")
        if loaded && !force && loadedMemberKey == memberKey { return }
        loaded = true
        loadedMemberKey = memberKey
        if !force {
            guard memberIds.contains(where: { app.contact(for: $0) == nil }) else { return }
        }
        let previewIds = Set(memberIds.prefix(shownCount))
        if let result = try? await API.shared.chatMembersPage(
            chatId: chatId,
            limit: shownCount,
            cursor: 0
        ) {
            fetchedMembers = result.members.filter { previewIds.contains($0.id) }
        }
    }

    private func upsertMember(_ user: User) {
        if let index = fetchedMembers.firstIndex(where: { $0.id == user.id }) {
            fetchedMembers[index] = user
        } else {
            fetchedMembers.append(user)
        }
    }

    private var gap: CGFloat {
        GroupMosaicGeometry.tileGap(for: size)
    }

    private func tileBox(index: Int, count: Int)
        -> (x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat,
            midX: CGFloat, midY: CGFloat) {
        let boxes = GroupMosaicGeometry.frames(
            in: CGRect(x: 0, y: 0, width: size, height: size),
            count: count,
            gap: gap
        )
        let box = boxes[min(max(0, index), boxes.count - 1)]
        let x = box.minX
        let y = box.minY
        let width = box.width
        let height = box.height
        return (x, y, width, height, x + width / 2, y + height / 2)
    }

    private func tileCornerRadius(width: CGFloat,
                                  height: CGFloat,
                                  count: Int) -> CGFloat {
        GroupMosaicGeometry.tileCornerRadius(
            for: CGRect(x: 0, y: 0, width: width, height: height),
            avatarSide: size,
            count: count
        )
    }

    @ViewBuilder
    private func tile(_ user: User?, index: Int, count: Int) -> some View {
        if memberIds.count > 9, index == 8 {
            Text(GroupMosaicGeometry.overflowText(for: memberIds.count))
                .font(pfStyled(
                    size: GroupMosaicGeometry.overflowFontSize(for: size),
                    weight: .semibold
                ))
                .foregroundColor(C.subLabel)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.dyn(0xE9E9EC, 0x292D32))
        } else if let path = user?.avatarPath, !path.isEmpty {
            RemoteImage(path: path, icon: "person.fill")
                .aspectRatio(contentMode: .fill)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
        } else {
            ZStack {
                Color.dyn(0xEAEAED, 0x2A2D31)
                Image(systemName: "person.fill")
                    .font(.system(size: tileIconSize(index: index, count: count),
                                  weight: .regular))
                    .foregroundColor(Color.dyn(0xC7C7CC, 0x777C84))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func tileIconSize(index: Int, count: Int) -> CGFloat {
        if count == 2 { return size * 0.20 }
        if count == 3 || count == 4 { return size * 0.20 }
        return size * 0.13
    }
}

struct QQAvatarFrame: View {
    var level: Int
    var size: CGFloat
    var circle: Bool = true
    var radius: CGFloat = 6

    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @State private var breathe = false
    @State private var sweep = false
    @State private var floaty = false
    @State private var rays = false

    private var tier: Int {
        if level >= 64 { return 3 }
        if level >= 16 { return 2 }
        if level >= 4 { return 1 }
        return 0
    }

    private var motionOn: Bool { size >= 52 }
    private var animationsOn: Bool { motionOn && surfaceMotionActive }

    private var band: CGFloat {
        switch tier {
        case 1:  return max(2.0, size * 0.055)
        case 2:  return max(2.8, size * 0.078)
        case 3:  return max(3.2, size * 0.094)
        default: return 0
        }
    }

    private var ring: AvatarRing { AvatarRing(circle: circle, radius: radius) }

    private var metal: AngularGradient {
        let stops: [Gradient.Stop]
        switch tier {
        case 1:
            stops = [
                .init(color: Color(hex: 0xF7FBFF), location: 0.00),
                .init(color: Color(hex: 0xAFC7E8), location: 0.14),
                .init(color: Color(hex: 0x6D8CBE), location: 0.30),
                .init(color: Color(hex: 0xD6E4F9), location: 0.48),
                .init(color: Color(hex: 0x8BA6CE), location: 0.66),
                .init(color: Color(hex: 0x5B78A9), location: 0.84),
                .init(color: Color(hex: 0xF7FBFF), location: 1.00)
            ]
        case 2:
            stops = [
                .init(color: Color(hex: 0xFFF9DC), location: 0.00),
                .init(color: Color(hex: 0xFFD25A), location: 0.16),
                .init(color: Color(hex: 0xD98A08), location: 0.32),
                .init(color: Color(hex: 0xFFF0B4), location: 0.50),
                .init(color: Color(hex: 0xE8A61E), location: 0.68),
                .init(color: Color(hex: 0xB06F04), location: 0.86),
                .init(color: Color(hex: 0xFFF9DC), location: 1.00)
            ]
        default:
            stops = [
                .init(color: Color(hex: 0xFFFCEC), location: 0.00),
                .init(color: Color(hex: 0xFFE07A), location: 0.14),
                .init(color: Color(hex: 0xCE8B09), location: 0.30),
                .init(color: Color(hex: 0xFFF6CE), location: 0.46),
                .init(color: Color(hex: 0xF0B72B), location: 0.62),
                .init(color: Color(hex: 0xA96806), location: 0.80),
                .init(color: Color(hex: 0xFFF1B0), location: 1.00)
            ]
        }
        return AngularGradient(gradient: Gradient(stops: stops), center: .center)
    }

    private func sweepArc(_ alpha: Double) -> AngularGradient {
        AngularGradient(
            gradient: Gradient(stops: [
                .init(color: Color.white.opacity(0), location: 0.00),
                .init(color: Color.white.opacity(0), location: 0.62),
                .init(color: Color.white.opacity(alpha * 0.40), location: 0.72),
                .init(color: Color.white.opacity(alpha), location: 0.79),
                .init(color: Color.white.opacity(alpha * 0.30), location: 0.87),
                .init(color: Color.white.opacity(0), location: 0.96),
                .init(color: Color.white.opacity(0), location: 1.00)
            ]),
            center: .center
        )
    }

    private var glowColor: Color { tier >= 3 ? Color(hex: 0xFFD34B) : (tier >= 2 ? Color(hex: 0xFFC93C) : Color(hex: 0xBBD4FF)) }

    var body: some View {
        ZStack {

            if tier >= 2 {
                Circle()
                    .fill(RadialGradient(colors: [glowColor.opacity(breathe ? 0.30 : 0.14), Color.clear],
                                         center: .center,
                                         startRadius: size * 0.46,
                                         endRadius: size * 0.62))
                    .frame(width: size * 1.24, height: size * 1.24)
                    .scaleEffect(breathe ? 1.02 : 0.98)
                    .allowsHitTesting(false)
            }

            if tier >= 2, animationsOn {
                SunBurstShape(rays: tier >= 3 ? 14 : 12)
                    .fill(Color.white.opacity(0.85))
                    .frame(width: size * 1.16, height: size * 1.16)
                    .rotationEffect(.degrees(rays ? 360 : 0))
                    .opacity(breathe ? 0.34 : 0.18)
                    .mask(ring.stroke(style: StrokeStyle(lineWidth: band * 1.5)).frame(width: size, height: size))
                    .allowsHitTesting(false)
            }

            if tier >= 1 {
                ring.stroke(metal, lineWidth: band)

                    .shadow(color: glowColor.opacity(tier >= 2 ? 0.45 : 0.30), radius: motionOn ? band * 0.9 : 0)
                    .allowsHitTesting(false)
            }

            if tier >= 1 {
                ring.stroke(Color.black.opacity(0.16), lineWidth: 0.7)
                    .padding(band * 0.52)
                    .allowsHitTesting(false)
                ring.stroke(Color.white.opacity(tier >= 2 ? 0.5 : 0.36), lineWidth: 0.8)
                    .padding(-band * 0.55)
                    .allowsHitTesting(false)
            }

            if tier >= 1 {
                ring.stroke(sweepArc(tier >= 3 ? 0.95 : (tier >= 2 ? 0.85 : 0.55)),
                            lineWidth: band * 1.05)
                    .rotationEffect(.degrees(sweep ? 360 : 0))
                    .shadow(color: (tier >= 2 ? Color(hex: 0xFFE9A6) : Color(hex: 0xDCEBFF)).opacity(0.9),
                            radius: motionOn ? band * 1.4 : 0)
                    .allowsHitTesting(false)
            }

            if tier >= 1 {
                ring.trim(from: 0.54, to: 0.80)
                    .stroke(Color.white.opacity(tier >= 2 ? 0.8 : 0.62),
                            style: StrokeStyle(lineWidth: band * 0.42, lineCap: .round))
                    .blur(radius: motionOn ? 0.5 : 0)
                    .allowsHitTesting(false)
            }

            if tier == 1 {
                QQGlyph(kind: .moon, size: max(10, size * 0.28))
                    .offset(x: -size * 0.33, y: size * 0.34 + (floaty ? -0.8 : 0.6))
                    .allowsHitTesting(false)
            }

            if tier >= 2, animationsOn {
                TwinkleStar(side: max(5, size * 0.16), color: glowColor, duration: 0.80)
                    .offset(x: -size * 0.44, y: -size * 0.20)
                TwinkleStar(side: max(4, size * 0.12), color: glowColor, duration: 1.10)
                    .offset(x: size * 0.22, y: size * 0.44)
                TwinkleStar(side: max(4, size * 0.13), color: glowColor, duration: 0.95)
                    .offset(x: -size * 0.24, y: size * 0.46)
            }
        }

        .frame(width: size, height: size)
        .onAppear {
            updateMotion(animationsOn)
        }
        .onChange(of: animationsOn) { active in
            updateMotion(active)
        }
    }

    private func updateMotion(_ active: Bool) {
        guard active, tier >= 1 else {
            withAnimation(.easeOut(duration: 0.18)) {
                sweep = false
                rays = false
                breathe = false
                floaty = false
            }
            return
        }
        withAnimation(.linear(duration: 3.6).repeatForever(autoreverses: false)) {
            sweep = true
        }
        if tier >= 2 {
            withAnimation(.linear(duration: 24).repeatForever(autoreverses: false)) {
                rays = true
            }
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
                breathe = true
            }
        }
        withAnimation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)) {
            floaty = true
        }
    }
}

struct TwinkleStar: View {
    var side: CGFloat
    var color: Color
    var duration: Double

    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @State private var on = false

    var body: some View {
        SparkleShape()
            .fill(Color.white)
            .frame(width: side, height: side)
            .shadow(color: color.opacity(0.9), radius: 2.5)
            .opacity(on ? 0.95 : 0.10)
            .scaleEffect(on ? 1 : 0.5)
            .allowsHitTesting(false)
            .onAppear {
                guard surfaceMotionActive else { return }
                withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) { on = true }
            }
            .onChange(of: surfaceMotionActive) { active in
                if active {
                    withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) {
                        on = true
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.16)) { on = false }
                }
            }
    }
}

struct AvatarRing: Shape {
    var circle: Bool
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        circle ? Path(ellipseIn: rect)
               : Path(roundedRect: rect, cornerRadius: radius + 1.5, style: .continuous)
    }
}

struct SunBurstShape: Shape {
    var rays: Int = 12

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let m = min(rect.width, rect.height)
        let r0 = m * 0.36
        let r1 = m * 0.56
        for i in 0..<max(3, rays) {
            let a = Double(i) * 2 * Double.pi / Double(max(3, rays))
            let half = Double.pi / Double(max(3, rays)) * 0.40
            p.move(to: CGPoint(x: c.x + CGFloat(cos(a - half)) * r0, y: c.y + CGFloat(sin(a - half)) * r0))
            p.addLine(to: CGPoint(x: c.x + CGFloat(cos(a)) * r1, y: c.y + CGFloat(sin(a)) * r1))
            p.addLine(to: CGPoint(x: c.x + CGFloat(cos(a + half)) * r0, y: c.y + CGFloat(sin(a + half)) * r0))
            p.closeSubpath()
        }
        return p
    }
}

struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        let k = 0.12
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.midY),
                       control: CGPoint(x: rect.midX + w * k, y: rect.midY - h * k))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                       control: CGPoint(x: rect.midX + w * k, y: rect.midY + h * k))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.midY),
                       control: CGPoint(x: rect.midX - w * k, y: rect.midY + h * k))
        p.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                       control: CGPoint(x: rect.midX - w * k, y: rect.midY - h * k))
        p.closeSubpath()
        return p
    }
}

struct CrownShape: Shape {
    enum Part { case body, band, both }
    var part: Part = .both

    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        if part != .band {

            p.move(to: CGPoint(x: rect.minX + w * 0.06, y: rect.minY + h * 0.72))
            p.addLine(to: CGPoint(x: rect.minX + w * 0.06, y: rect.minY + h * 0.30))
            p.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.27, y: rect.minY + h * 0.54),
                           control: CGPoint(x: rect.minX + w * 0.10, y: rect.minY + h * 0.13))
            p.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.38, y: rect.minY + h * 0.38),
                           control: CGPoint(x: rect.minX + w * 0.31, y: rect.minY + h * 0.48))
            p.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.50, y: rect.minY + h * 0.18),
                           control: CGPoint(x: rect.minX + w * 0.42, y: rect.minY + h * 0.42))
            p.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.62, y: rect.minY + h * 0.38),
                           control: CGPoint(x: rect.minX + w * 0.58, y: rect.minY + h * 0.42))
            p.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.73, y: rect.minY + h * 0.54),
                           control: CGPoint(x: rect.minX + w * 0.69, y: rect.minY + h * 0.48))
            p.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.94, y: rect.minY + h * 0.30),
                           control: CGPoint(x: rect.minX + w * 0.90, y: rect.minY + h * 0.13))
            p.addLine(to: CGPoint(x: rect.minX + w * 0.94, y: rect.minY + h * 0.72))
            p.closeSubpath()
        }
        if part != .body {
            p.addRoundedRect(in: CGRect(x: rect.minX + w * 0.03, y: rect.minY + h * 0.68,
                                        width: w * 0.94, height: h * 0.30),
                             cornerSize: CGSize(width: w * 0.12, height: h * 0.15))
        }
        return p
    }
}

struct CrownBadge: View {
    var size: CGFloat
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @State private var glint = false
    @State private var floaty = false
    @State private var tilt = false

    private var depth: CGFloat { max(0.8, size * 0.10) }

    var body: some View {
        ZStack {

            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0xFFD34B).opacity(glint ? 0.38 : 0.20), Color.clear],
                                     center: .center, startRadius: size * 0.24, endRadius: size * 0.62))
                .frame(width: size * 1.30, height: size * 1.30)

            CrownShape(part: .both)
                .fill(Color.black.opacity(0.20))
                .frame(width: size, height: size)
                .blur(radius: max(0.8, size * 0.10))
                .offset(y: depth * 1.8)
            CrownShape(part: .both)
                .fill(LinearGradient(colors: [Color(hex: 0xB87C08), Color(hex: 0x7E5204)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size)
                .offset(y: depth)

            CrownShape(part: .body)
                .fill(LinearGradient(colors: [Color(hex: 0xFFFCE8), Color(hex: 0xFFD24A), Color(hex: 0xC8890C)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size)

            CrownShape(part: .body)
                .fill(LinearGradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0.0)],
                                     startPoint: .top, endPoint: .center))
                .frame(width: size, height: size)

            CrownShape(part: .band)
                .fill(LinearGradient(colors: [Color(hex: 0xFFF6C4), Color(hex: 0xF0B72B), Color(hex: 0xA96806)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size)
            Rectangle()
                .fill(Color(hex: 0x9A6400).opacity(0.45))
                .frame(width: size * 0.90, height: max(0.5, size * 0.035))
                .offset(y: -size * 0.155)

            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0xFF9A9A), Color(hex: 0xE23B3B), Color(hex: 0x8E1412)],
                                     center: UnitPoint(x: 0.35, y: 0.3),
                                     startRadius: 0, endRadius: size * 0.13))
                .frame(width: size * 0.22, height: size * 0.22)
                .offset(y: size * 0.16)
            Circle()
                .fill(Color.white.opacity(0.9))
                .frame(width: size * 0.055, height: size * 0.055)
                .offset(x: -size * 0.035, y: size * 0.125)

            CrownShape(part: .both)
                .stroke(Color(hex: 0x8E5E06).opacity(0.5), lineWidth: max(0.5, size * 0.05))
                .frame(width: size, height: size)

            SparkleShape()
                .fill(Color.white)
                .frame(width: size * 0.30, height: size * 0.30)
                .offset(x: size * 0.38, y: -size * 0.30)
                .opacity(glint ? 0.95 : 0)
                .scaleEffect(glint ? 1 : 0.4)
        }
        .frame(width: size, height: size)

        .rotation3DEffect(.degrees(tilt ? 9 : -7), axis: (x: 0.15, y: 1, z: 0), perspective: 0.55)
        .offset(y: floaty ? -1.2 : 0.6)
        .onAppear {
            guard surfaceMotionActive else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { glint = true }
            withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) { floaty = true }
            withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) { tilt = true }
        }
        .onChange(of: surfaceMotionActive) { active in
            if active {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { glint = true }
                withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) { floaty = true }
                withAnimation(.easeInOut(duration: 3.4).repeatForever(autoreverses: true)) { tilt = true }
            } else {
                withAnimation(.easeOut(duration: 0.16)) {
                    glint = false
                    floaty = false
                    tilt = false
                }
            }
        }
    }
}

struct Glyph3D: View {
    var kind: QQGlyphKind
    var size: CGFloat

    private var depth: CGFloat { max(0.6, size * 0.11) }
    private var eoFill: FillStyle { FillStyle(eoFill: kind == .moon) }

    private var front: [Color] {
        switch kind {
        case .star:  return [Color(hex: 0xFFF8CC), Color(hex: 0xFFD23F), Color(hex: 0xE39A00)]
        case .sun:   return [Color(hex: 0xFFF2AE), Color(hex: 0xFFB01F), Color(hex: 0xE17000)]
        case .moon:  return [Color(hex: 0xFFFFFF), Color(hex: 0xD8E6FA), Color(hex: 0x91AACF)]
        case .crown: return [Color(hex: 0xFFFBE2), Color(hex: 0xFFD24A), Color(hex: 0xC8890C)]
        }
    }

    private var side: Color {
        switch kind {
        case .star:  return Color(hex: 0xBC7C00)
        case .sun:   return Color(hex: 0xAC5600)
        case .moon:  return Color(hex: 0x6F87A8)
        case .crown: return Color(hex: 0x8E5E06)
        }
    }

    private var edge: Color {
        kind == .moon ? Color(hex: 0x5E7699).opacity(0.40) : Color(hex: 0x6B4400).opacity(0.40)
    }

    var body: some View {
        ZStack {

            QQGlyphShape(kind: kind)
                .fill(Color.black.opacity(0.20), style: eoFill)
                .frame(width: size, height: size)
                .blur(radius: max(0.7, size * 0.10))
                .offset(y: depth * 1.6)

            QQGlyphShape(kind: kind)
                .fill(side, style: eoFill)
                .frame(width: size, height: size)
                .offset(y: depth)

            QQGlyphShape(kind: kind)
                .fill(LinearGradient(colors: front, startPoint: .top, endPoint: .bottom), style: eoFill)
                .frame(width: size, height: size)
                .overlay {
                    if kind != .moon {
                        QQGlyphShape(kind: kind)
                            .stroke(edge, lineWidth: max(0.4, size * 0.045))
                    }
                }

            QQGlyphShape(kind: kind)
                .fill(LinearGradient(colors: [Color.white.opacity(0.55), Color.white.opacity(0.0)],
                                     startPoint: .top, endPoint: .center), style: eoFill)
                .frame(width: size, height: size)

            Ellipse()
                .fill(Color.white.opacity(0.88))
                .frame(width: size * 0.22, height: size * 0.12)
                .rotationEffect(.degrees(-25))
                .offset(x: -size * 0.15, y: -size * 0.22)
                .blur(radius: max(0.2, size * 0.02))
        }
        .frame(width: size, height: size)
    }
}

struct MoonBadge: View {
    var size: CGFloat
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive
    @State private var glow = false

    var body: some View {
        ZStack {

            QQGlyphShape(kind: .moon)
                .fill(Color.black.opacity(0.18), style: FillStyle(eoFill: true))
                .frame(width: size, height: size)
                .blur(radius: max(0.6, size * 0.10))
                .offset(y: size * 0.16)
            QQGlyphShape(kind: .moon)
                .fill(Color(hex: 0x6F87A8), style: FillStyle(eoFill: true))
                .frame(width: size, height: size)
                .offset(y: size * 0.09)

            QQGlyphShape(kind: .moon)
                .fill(LinearGradient(colors: [Color(hex: 0xFFFFFF), Color(hex: 0xD8E6FA), Color(hex: 0x91AACF)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing),
                      style: FillStyle(eoFill: true))
                .frame(width: size, height: size)

            QQGlyphShape(kind: .moon)
                .fill(LinearGradient(colors: [Color.white.opacity(0.7), Color.white.opacity(0.0)],
                                     startPoint: .top, endPoint: .center),
                      style: FillStyle(eoFill: true))
                .frame(width: size, height: size)
        }
        .frame(width: size, height: size)
        .shadow(color: Color(hex: 0xBBD4FF).opacity(glow ? 0.7 : 0.28), radius: size * 0.30)
        .onAppear {
            guard surfaceMotionActive else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { glow = true }
        }
        .onChange(of: surfaceMotionActive) { active in
            if active {
                withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                    glow = true
                }
            } else {
                withAnimation(.easeOut(duration: 0.16)) { glow = false }
            }
        }
    }
}

func maskPhone(_ s: String) -> String {
    let digits = s.filter { $0.isNumber }
    guard digits.count >= 7 else { return s }
    let head = digits.prefix(3)
    let tail = digits.suffix(4)
    return "\(head)****\(tail)"
}

enum TimeFmt {
    static let isoFrac: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    static let isoPlain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    private static var dateMemo: [String: Date] = [:]
    private static let dateMemoLock = NSLock()
    private static var localizedFormatters: [String: DateFormatter] = [:]
    private static var localizedRelativeFormatters: [String: RelativeDateTimeFormatter] = [:]
    private static let localizedFormatterLock = NSLock()

    static func date(_ s: String?) -> Date? {
        guard let s = s, !s.isEmpty else { return nil }
        dateMemoLock.lock()
        if let hit = dateMemo[s] { dateMemoLock.unlock(); return hit }
        dateMemoLock.unlock()
        guard let d = isoFrac.date(from: s) ?? isoPlain.date(from: s) else { return nil }
        dateMemoLock.lock()

        if dateMemo.count > 12_000 { dateMemo.removeAll(keepingCapacity: true) }
        dateMemo[s] = d
        dateMemoLock.unlock()
        return d
    }

    private static func make(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = format
        return f
    }
    private static let fHM24 = make("HH:mm")
    private static let fHM12 = make("h:mm")
    private static let fWeekday = make("EEEE")
    private static let fMonthDay = make("M月d日")
    private static let fYearMonthDay = make("yyyy年M月d日")

    private static func formatter(template: String,
                                  fallback: String) -> DateFormatter {
        let key = "\(Lang.code)|\(template)"
        localizedFormatterLock.lock()
        if let hit = localizedFormatters[key] {
            localizedFormatterLock.unlock()
            return hit
        }
        localizedFormatterLock.unlock()
        let locale = LangStore.shared.locale
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = Calendar.current
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = DateFormatter.dateFormat(
            fromTemplate: template,
            options: 0,
            locale: locale
        ) ?? fallback
        localizedFormatterLock.lock()
        localizedFormatters[key] = formatter
        localizedFormatterLock.unlock()
        return formatter
    }

    private static func relativeFormatter() -> RelativeDateTimeFormatter {
        let key = Lang.code
        localizedFormatterLock.lock()
        if let hit = localizedRelativeFormatters[key] {
            localizedFormatterLock.unlock()
            return hit
        }
        localizedFormatterLock.unlock()
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = LangStore.shared.locale
        formatter.calendar = Calendar.current
        formatter.dateTimeStyle = .named
        formatter.unitsStyle = .short
        localizedFormatterLock.lock()
        localizedRelativeFormatters[key] = formatter
        localizedFormatterLock.unlock()
        return formatter
    }

    private static func clock(_ date: Date) -> String {
        formatter(template: "jm", fallback: "HH:mm").string(from: date)
    }

    static func monthAbbreviated(_ date: Date) -> String {
        formatter(template: "MMM", fallback: "M月").string(from: date)
    }

    static func dayNumber(_ date: Date) -> String {
        formatter(template: "d", fallback: "d").string(from: date)
    }

    static func weekdayAbbreviated(_ date: Date) -> String {
        formatter(template: "EEE", fallback: "EEE").string(from: date)
    }

    static func monthDay(_ date: Date) -> String {
        formatter(template: "MMMd", fallback: "M月d日").string(from: date)
    }

    static func yearMonthDay(_ date: Date) -> String {
        formatter(template: "yMMMd", fallback: "yyyy年M月d日")
            .string(from: date)
    }

    static func messageTimestamp(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return formatter(template: "jm", fallback: "HH:mm")
                .string(from: date)
        }
        if calendar.isDate(date, equalTo: Date(), toGranularity: .year) {
            return formatter(template: "MMMdjm", fallback: "M月d日 HH:mm")
                .string(from: date)
        }
        return formatter(template: "yMMMdjm", fallback: "yyyy年M月d日 HH:mm")
            .string(from: date)
    }
    private static let fConversationClock: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.calendar = Calendar.current
        f.timeZone = TimeZone.current
        f.dateFormat = "h:mm"
        return f
    }()
    private static let fBill = make("yyyy年M月d日 H:mm:ss")

    static func listApple(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        let cal = Calendar.current
        let clock = clock(d)
        let age = max(0, Date().timeIntervalSince(d))
        if age < 60 { return Tr("刚刚") }
        if age < 3600 {
            return relativeFormatter().localizedString(for: d, relativeTo: Date())
        }
        if cal.isDateInToday(d) { return clock }
        if cal.isDateInYesterday(d) {
            return Tr("昨天")
        }
        let days = cal.dateComponents([.day],
                                      from: cal.startOfDay(for: d),
                                      to: cal.startOfDay(for: Date())).day ?? 99
        if days == 2 {
            return Tr("前天")
        }
        if days < 7 {
            return formatter(template: "EEEE", fallback: "EEEE")
                .string(from: d)
        }
        return cal.isDate(d, equalTo: Date(), toGranularity: .year)
            ? formatter(template: "MMMd", fallback: "M月d日")
                .string(from: d)
            : formatter(template: "yMMMd", fallback: "yyyy年M月d日")
                .string(from: d)
    }

    static func listConversation(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        if Lang.isEnglish || Lang.isRussian {
            return listApple(s)
        }
        let cal = Calendar.current
        let age = max(0, Date().timeIntervalSince(d))
        if age < 60 { return "刚刚" }
        if age < 3600 {
            return "\(max(1, Int(age / 60)))分钟前"
        }
        let clock = conversationPeriod(for: d)
            + fConversationClock.string(from: d)
        if cal.isDateInToday(d) {
            return clock
        }
        if cal.isDateInYesterday(d) {
            return "昨天"
        }
        let days = cal.dateComponents([.day],
                                      from: cal.startOfDay(for: d),
                                      to: cal.startOfDay(for: Date())).day ?? 99
        if days == 2 { return "前天" }
        if days < 7 {
            return formatter(template: "EEEE", fallback: "EEEE")
                .string(from: d)
        }
        return cal.isDate(d, equalTo: Date(), toGranularity: .year)
            ? formatter(template: "MMMd", fallback: "M月d日")
                .string(from: d)
            : formatter(template: "yMMMd", fallback: "yyyy年M月d日")
                .string(from: d)
    }

    private static func conversationPeriod(for date: Date) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        switch hour {
        case 0..<6: return "凌晨"
        case 6..<9: return "早上"
        case 9..<12: return "上午"
        case 12..<13: return "中午"
        case 13..<18: return "下午"
        default: return "晚上"
        }
    }

    static func list(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        if Lang.code != "zh" { return listApple(s) }
        let cal = Calendar.current
        if cal.isDateInToday(d) {
            return clock(d)
        }
        if cal.isDateInYesterday(d) {
            return relativeFormatter().localizedString(for: d, relativeTo: Date())
        }
        let days = cal.dateComponents([.day],
                                      from: cal.startOfDay(for: d),
                                      to: cal.startOfDay(for: Date())).day ?? 99

        if days == 2 {
            return relativeFormatter().localizedString(for: d, relativeTo: Date())
        }
        if days < 7 {
            return formatter(template: "EEEE", fallback: "EEEE")
                .string(from: d)
        }
        return cal.isDate(d, equalTo: Date(), toGranularity: .year)
            ? formatter(template: "MMMd", fallback: "M月d日")
                .string(from: d)
            : formatter(template: "yMMMd", fallback: "yyyy年M月d日")
                .string(from: d)
    }

    static func bubble(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        if Lang.code != "zh" { return listApple(s) }
        let cal = Calendar.current
        let clock = clock(d)
        if cal.isDateInToday(d) {
            return clock
        }

        let days = cal.dateComponents([.day],
                                      from: cal.startOfDay(for: d),
                                      to: cal.startOfDay(for: Date())).day ?? 99
        if days == 1 { return "昨天 " + clock }
        if days == 2 { return "前天 " + clock }
        if days < 7 { return fWeekday.string(from: d) + " " + clock }
        let day = cal.isDate(d, equalTo: Date(), toGranularity: .year)
            ? fMonthDay.string(from: d)
            : fYearMonthDay.string(from: d)
        return day + " " + clock
    }

    static func messageClock(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        return clock(d)
    }

    static func messageClock(_ date: Date) -> String {
        clock(date)
    }

    static func minutesBetween(_ a: String?, _ b: String?) -> Int {
        guard let d1 = date(a), let d2 = date(b) else { return 9999 }
        return abs(Int(d2.timeIntervalSince(d1) / 60))
    }

    static func bill(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        if Lang.code != "zh" {
            return formatter(template: "yMMMdHms", fallback: "yyyy年M月d日 H:mm:ss")
                .string(from: d)
        }
        return fBill.string(from: d)
    }

    private static let fMonthDayWeek = make("M月d日 EEEE")

    static func billDay(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        if Lang.code != "zh" {
            return formatter(template: "MMMdEEEE", fallback: "M月d日 EEEE")
                .string(from: d)
        }
        let cal = Calendar.current
        if cal.isDateInToday(d) { return "今天" }
        if cal.isDateInYesterday(d) { return "昨天" }
        return fMonthDayWeek.string(from: d)
    }

    static func billDayKey(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d",
                      parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func billMonthKey(_ s: String?) -> String {
        String(billDayKey(s).prefix(7))
    }

    static func billClock(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        return clock(d)
    }

    static func ago(_ s: String?) -> String {
        guard let d = date(s) else { return "" }
        if Lang.code != "zh" {
            return relativeFormatter().localizedString(
                for: d,
                relativeTo: Date()
            )
        }

        let cal = Calendar.current
        let secs = Date().timeIntervalSince(d)
        if secs < 60 { return "刚刚" }
        if secs < 3600 { return "\(Int(secs / 60))分钟前" }
        if cal.isDateInToday(d) { return "\(max(1, Int(secs / 3600)))小时前" }
        if cal.isDateInYesterday(d) { return "昨天" }
        let days = cal.dateComponents([.day],
                                      from: cal.startOfDay(for: d),
                                      to: cal.startOfDay(for: Date())).day ?? 99
        if days == 2 { return "前天" }
        if days < 7 { return "\(days)天前" }
        let sameYear = cal.component(.year, from: d) == cal.component(.year, from: Date())
        return sameYear ? fMonthDay.string(from: d) : fYearMonthDay.string(from: d)
    }
}

private var pinyinMemo: [String: String] = [:]

func pinyinInitial(_ text: String) -> String {
    if let hit = pinyinMemo[text] { return hit }
    let value = pinyinInitialRaw(text)
    if pinyinMemo.count > 4000 { pinyinMemo.removeAll(keepingCapacity: true) }
    pinyinMemo[text] = value
    return value
}

private func pinyinInitialRaw(_ text: String) -> String {
    guard !text.isEmpty else { return "#" }
    let first = String(text[text.startIndex])
    if first.range(of: "^[A-Za-z]$", options: .regularExpression) != nil {
        return first.uppercased()
    }
    var latin = first.applyingTransform(StringTransform.toLatin, reverse: false) ?? first
    latin = latin.applyingTransform(StringTransform.stripDiacritics, reverse: false) ?? latin
    latin = latin.trimmingCharacters(in: .whitespacesAndNewlines)
    if let c = latin.first, c.isLetter { return String(c).uppercased() }
    return "#"
}

struct HairLine: View {
    var inset: CGFloat = 0
    var trailingInset: CGFloat = 0
    var color: Color = C.hairline
    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: XDesign.Stroke.hairline)
            .padding(.leading, inset)
            .padding(.trailing, trailingInset)
    }
}

struct Chevron: View {
    var size: CGFloat = 9
    var line: CGFloat = 1.6
    var color: Color = C.arrow
    var body: some View {
        Path { p in
            p.move(to: CGPoint(x: 0, y: 0))
            p.addLine(to: CGPoint(x: size, y: 0))
            p.addLine(to: CGPoint(x: size, y: size))
        }
        .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .square, lineJoin: .miter))
        .frame(width: size, height: size)
        .rotationEffect(.degrees(45))
        .frame(width: size * 1.4, height: size * 1.4)
    }
}

enum RichText {
    private final class CachedLinkText: NSObject {
        let value: AttributedString

        init(_ value: AttributedString) {
            self.value = value
        }
    }

    private static let linkRegex = try? NSRegularExpression(
        pattern: "(?:https?://|www\\.)[A-Za-z0-9._~:/?#@!$&'*+,;=%\\[\\]-]+"
            + "|(?:[A-Za-z0-9-]+\\.)+(?:com|cn|net|org|io|cc|me|tv|xyz|top|vip|shop|info|edu|gov|co|app|dev)"
            + "(?:/[A-Za-z0-9._~:/?#@!$&'*+,;=%\\[\\]-]*)?",
        options: [.caseInsensitive]
    )
    private static let linkCache: NSCache<NSString, CachedLinkText> = {
        let cache = NSCache<NSString, CachedLinkText>()
        cache.countLimit = 512
        return cache
    }()
    private static let badHostFragments = [
        "casino", "poker", "baccarat", "roulette", "gambling", "lottery",
        "jackpot", "porn", "xxx", "hentai", "onlyfans", "escort",
        "cocaine", "heroin"
    ]
    private static let badHostLabels: Set<String> = [
        "bet", "sex", "xxx", "porn", "av", "jav", "toto", "adult"
    ]
    private static let badHostLabelRegex = try? NSRegularExpression(
        pattern: #"^(18|91|av|jav)?(av|jav|porn|xxx|sex)\d*$"#
    )
    private static let badPathFragments = [
        "/casino", "/bet", "/poker", "/porn", "/xxx", "/sex", "/adult"
    ]

    static func looksLikeCode(_ line: String) -> Bool {
        let t = line.trimmingCharacters(in: .whitespaces)
        if t.isEmpty { return false }
        if let re = linkRegex,
           re.firstMatch(
               in: line,
               range: NSRange(location: 0, length: (line as NSString).length)
           ) != nil {
            return false
        }

        if t.unicodeScalars.contains(where: { $0.value >= 0x2E80 }) { return false }
        if t.hasPrefix("```") { return true }
        if line.hasPrefix("  ") || line.hasPrefix("\t") { return true }
        if t.hasSuffix(";") || t.hasSuffix("{") || t.hasSuffix("}") { return true }
        if t.contains("</") || t.contains("/>") || t.contains("()") { return true }
        return false
    }

    static func allowsInlineLinkDetection(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("```") else { return false }
        return true
    }

    static func lines(_ raw: String, size: CGFloat) -> AttributedString {
        let s = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let mono = Font.system(size: max(11, size - 1.5), design: .monospaced)

        let base = pf(size)
        var out = AttributedString()
        let arr = s.split(separator: "\n", omittingEmptySubsequences: false)
        for (i, sub) in arr.enumerated() {
            let line = String(sub)
            if looksLikeCode(line) {
                var seg = AttributedString(line)
                seg.font = mono
                out += seg
            } else {
                var seg = linkified(line)
                seg.font = base
                out += seg
            }
            if i < arr.count - 1 { out += AttributedString("\n") }
        }
        return out
    }

    static func linkified(_ s: String) -> AttributedString {
        if s.isEmpty { return AttributedString() }
        let cacheKey = s as NSString
        if let cached = linkCache.object(forKey: cacheKey) {
            return cached.value
        }
        var out = AttributedString()
        let src = s as NSString
        guard let re = linkRegex else {
            return AttributedString(s)
        }
        var cursor = 0
        re.enumerateMatches(in: s, range: NSRange(location: 0, length: src.length)) { m, _, _ in
            guard let m = m else { return }
            if m.range.location > cursor {
                out += AttributedString(src.substring(with: NSRange(location: cursor,
                                                                    length: m.range.location - cursor)))
            }
            var token = src.substring(with: m.range)

            let trailing = ".,;:!?)]}>\"'"
            var tail = ""
            while let last = token.last, trailing.contains(last) {
                tail = String(last) + tail
                token.removeLast()
            }
            let full = token.lowercased().hasPrefix("http") ? token : "https://" + token
            var seg = AttributedString(token)
            if let u = URL(string: full) {

                if !looksBadLink(u) {
                    seg.link = u
                    seg.foregroundColor = Color.dyn(0x576B95, 0x7D90B8)
                }
            }
            out += seg
            if !tail.isEmpty { out += AttributedString(tail) }
            cursor = m.range.location + m.range.length
        }
        if cursor < src.length { out += AttributedString(src.substring(from: cursor)) }
        linkCache.setObject(CachedLinkText(out), forKey: cacheKey)
        return out
    }

    static func allowsInlineLinkification(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let lower = trimmed.lowercased()
        let singleToken = !trimmed.contains(where: { $0.isWhitespace })
        if singleToken && (
            lower.hasPrefix("http://")
                || lower.hasPrefix("https://")
                || lower.hasPrefix("www.")
        ) {
            return true
        }
        guard !looksLikeCode(trimmed) else { return false }
        let lineBreaks = trimmed.reduce(into: 0) { count, character in
            if character == "\n" { count += 1 }
        }
        return trimmed.count <= 240 && lineBreaks <= 4
    }

    static func looksBadLink(_ url: URL) -> Bool {
        let host = (url.host ?? "").lowercased()
        for w in badHostFragments where host.contains(w) { return true }
        for lb in host.split(separator: ".") {
            let s = String(lb)
            if badHostLabels.contains(s) { return true }
            if let regex = badHostLabelRegex,
               regex.firstMatch(in: s, range: NSRange(location: 0, length: (s as NSString).length)) != nil {
                return true
            }
        }
        let path = (url.path + "?" + (url.query ?? "")).lowercased()
        for w in badPathFragments where path.contains(w) {
            return true
        }
        return false
    }
}

enum UnreadBadgeText {
    static func isOverflow(_ count: Int) -> Bool {
        max(0, count) > 99
    }

    static func value(_ count: Int) -> String {
        isOverflow(count) ? "•••" : "\(max(0, count))"
    }
}

struct UnreadBadge: View {
    let count: Int

    var border: Color = C.cardBg
    var body: some View {
        if count > 0 {
            Text(UnreadBadgeText.value(count))
                .font(pf(12, .semibold))
                .foregroundColor(.white)
                .tracking(UnreadBadgeText.isOverflow(count) ? -1.2 : 0)
                .padding(.horizontal, count > 9 ? 5 : 0)
                .frame(minWidth: 18, minHeight: 18)

                .background(Capsule().fill(ChatNotificationVisual.gradient))
                .overlay(Capsule().stroke(border, lineWidth: 1.2))
                .overlay {
                    Capsule()
                        .strokeBorder(
                            Color.white.opacity(0.20),
                            lineWidth: 0.5
                        )
                        .padding(0.75)
                }
                .overlay(alignment: .top) {
                    Capsule()
                        .fill(ChatNotificationVisual.specular)
                        .frame(height: 8)
                        .padding(.horizontal, 1.5)
                        .padding(.top, 1)
                        .allowsHitTesting(false)
                }
                .shadow(
                    color: Color.black.opacity(0.16),
                    radius: 2,
                    y: 1
                )
        }
    }
}

enum ChatNotificationVisual {
    static let ui = UIColor(hex: 0xFA5151)
    static let uiTop = UIColor(hex: 0xFF716A)
    static let uiDepth = UIColor(hex: 0xDB353C)
    static var color: Color { Color(uiColor: ui) }
    static var gradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(uiColor: uiTop),
                Color(uiColor: ui),
                Color(uiColor: uiDepth)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    static var specular: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.44),
                Color.white.opacity(0.10),
                Color.clear
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

struct UnreadDot: View {
    var size: CGFloat = 10

    var border: Color = C.cardBg
    var body: some View {
        Circle()
            .fill(ChatNotificationVisual.gradient)
            .frame(width: size, height: size)
            .overlay(alignment: .top) {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.42),
                                Color.white.opacity(0.08),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: size * 0.64,
                           height: size * 0.32)
                    .offset(y: size * 0.12)
                    .allowsHitTesting(false)
            }
            .overlay(Circle().stroke(border, lineWidth: 1.4))
            .overlay {
                Circle()
                    .strokeBorder(
                        Color.white.opacity(0.20),
                        lineWidth: 0.5
                    )
                    .padding(0.75)
            }
            .shadow(color: .black.opacity(0.18), radius: 1.8, y: 0.9)
    }
}

enum CheckmarkVisual {
    static let blue = Color(uiColor: .systemBlue)
}

struct SelectionCheck: View {
    let selected: Bool
    var size: CGFloat = 20
    var tint: Color = CheckmarkVisual.blue
    var idleInk: Color = C.subLabel

    var body: some View {
        ZStack {
            Circle()
                .fill(selected ? tint : Color.clear)
            Circle()
                .strokeBorder(
                    selected ? tint : idleInk.opacity(0.58),
                    lineWidth: selected ? 0 : 1.3
                )
            if selected {
                Image(systemName: "checkmark")
                    .font(.system(
                        size: size * 0.48,
                        weight: .bold
                    ))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .overlay {
            Circle()
                .strokeBorder(
                    Color.white.opacity(selected ? 0.24 : 0),
                    lineWidth: 0.6
                )
        }
        .accessibilityHidden(true)
    }
}

enum VoicePlayed {
    private static let key = "chris.voice.played"
    private static let cap = 500

    static func isPlayed(_ id: String) -> Bool {
        if id.isEmpty { return true }
        return list().contains(id)
    }

    static func markPlayed(_ id: String) {
        guard !id.isEmpty else { return }
        var arr = list()
        arr.removeAll { $0 == id }
        arr.append(id)
        if arr.count > cap { arr.removeFirst(arr.count - cap) }
        UserDefaults.standard.set(arr, forKey: key)
    }

    private static func list() -> [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }
}

enum VoiceText {
    private static let key = "chris.voice.text"
    private static let orderKey = "chris.voice.text.order"
    private static let cap = 300

    static func get(_ id: String) -> String? {
        guard !id.isEmpty else { return nil }
        return map()[id]
    }

    static func set(_ id: String, _ text: String) {
        guard !id.isEmpty, !text.isEmpty else { return }
        var m = map()
        m[id] = text
        var order = UserDefaults.standard.stringArray(forKey: orderKey) ?? []
        order.removeAll { $0 == id }
        order.append(id)
        while order.count > cap {
            let old = order.removeFirst()
            m.removeValue(forKey: old)
        }
        UserDefaults.standard.set(m, forKey: key)
        UserDefaults.standard.set(order, forKey: orderKey)
    }

    private static func map() -> [String: String] {
        (UserDefaults.standard.dictionary(forKey: key) as? [String: String]) ?? [:]
    }
}

enum IconOverrides {
    static var map: [String: String] = [:]

    static func custom(_ key: String) -> String? {
        if let v = map[key], !v.isEmpty { return v }
        return nil
    }

    private static func keyOf(_ markup: String) -> String? {
        guard let r = markup.range(of: "data-key=\"") else { return nil }
        let rest = markup[r.upperBound...]
        guard let end = rest.firstIndex(of: "\"") else { return nil }
        let k = String(rest[rest.startIndex..<end])
        return k.isEmpty ? nil : k
    }

    static func markup(_ builtin: String) -> String {
        if let k = keyOf(builtin), let v = custom(k) { return v }
        return builtin
    }
}

struct FlexIcon: View {
    var custom: String?
    var size: CGFloat
    var color: Color
    var symbol: String
    var weight: Font.Weight = .regular

    var body: some View {
        if let v = custom, !v.isEmpty {
            if v.hasPrefix("<svg") {

                SVGIcon(markup: v, size: size, color: color, direct: true)
            } else if v.hasPrefix("http") || v.hasPrefix("/uploads") || v.hasPrefix("data:") {
                RemoteImage(path: v).frame(width: size, height: size)
            } else {
                Text(v)
                    .font(pfStyled(size: size * 0.86))
                    .foregroundColor(color)
                    .frame(width: size, height: size)
            }
        } else {
            Image(systemName: symbol)
                .font(.system(size: size, weight: weight))
                .foregroundColor(color)
                .frame(width: size, height: size)
        }
    }
}

struct HidesTabBar: ViewModifier {
    @EnvironmentObject var app: AppState

    func body(content: Content) -> some View {
        content
            .onAppear { app.tabBarDepth += 1 }
            .onDisappear { app.tabBarDepth = max(0, app.tabBarDepth - 1) }
    }
}

extension View {
    @ViewBuilder
    func hidesTabBar(_ hidden: Bool = true) -> some View {
        if hidden {
            modifier(HidesTabBar())
        } else {
            self
        }
    }
}

/// 小程序的统一悬浮控制：右侧只有一个大圆点和三个点。
/// 外层页面不画导航栏、标题栏或第二层窗口，网页/游戏内容直接铺满全屏。
struct GameWindowCapsule: View {
    var onMenu: () -> Void
    var onClose: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: onMenu) {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 46, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("更多"))

            Rectangle()
                .fill(Color.white.opacity(0.24))
                .frame(width: 0.5, height: 19)

            Button(action: onClose) {
                ZStack {
                    Circle()
                        .stroke(Color.white, lineWidth: 1.7)
                        .frame(width: 20, height: 20)
                    Circle()
                        .fill(Color.white)
                        .frame(width: 8, height: 8)
                }
                .frame(width: 48, height: 34)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tr("关闭"))
        }
        .background(Capsule(style: .continuous).fill(Color.black.opacity(0.38)))
        .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.20), lineWidth: 0.6))
        .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
    }
}

struct TapAvatarCard: ViewModifier {
    @Binding var cardUser: User?
    @EnvironmentObject private var app: AppState

    @State private var nextMoments: User?
    @State private var pendingChat: Chat?
    @State private var pendingMoments: User?
    @State private var routingChat = false

    func body(content: Content) -> some View {
        content
            .fullScreenCover(
                item: $cardUser,
                onDismiss: {
                    if let moments = pendingMoments {
                        pendingMoments = nil
                        Task { @MainActor in
                            await Task.yield()
                            nextMoments = moments
                        }
                    } else if let chat = pendingChat {
                        pendingChat = nil
                        app.presentChatAfterCardDismissal(chat)
                        routingChat = false
                    } else {
                        routingChat = false
                    }
                }
            ) { u in
                NavigationStack {
                    ContactCardView(user: u,
                                    onOpenChat: { chat in
                                        guard !routingChat else { return }
                                        routingChat = true
                                        app.prepareChatForImmediatePresentation(chat)
                                        pendingChat = chat
                                        cardUser = nil
                                    },
                                    onOpenMoments: { _ in
                                        pendingMoments = u
                                        cardUser = nil
                                    })
                        .environmentObject(app)
                }
            }
            .fullScreenCover(item: $nextMoments) { target in
                NavigationStack {
                    MomentsView(target: target)
                        .environmentObject(app)
                }
            }
    }
}

struct ZoomableRemoteImage: View {
    var path: String

    var onDoubleTap: (() -> Void)? = nil
    @State private var scale: CGFloat = 1
    @State private var baseScale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var baseOffset: CGSize = .zero
    @State private var dragStart: CGSize = .zero
    @State private var originalImage: UIImage?

    private var magnify: some Gesture {
        MagnificationGesture()
            .onChanged { v in scale = min(4, max(1, baseScale * v)) }
            .onEnded { _ in
                baseScale = scale
                if scale <= 1.02 {
                    withAnimation(.easeOut(duration: 0.2)) {
                        scale = 1; baseScale = 1; offset = .zero; baseOffset = .zero
                    }
                }
            }
    }
    private var doubleTap: some Gesture {
        TapGesture(count: 2).onEnded {
            onDoubleTap?()
            withAnimation(.easeOut(duration: 0.22)) {
                if scale > 1.02 {
                    scale = 1; baseScale = 1; offset = .zero; baseOffset = .zero
                } else {
                    scale = 2.5; baseScale = 2.5
                }
            }
        }
    }
    private var pan: some Gesture {
        DragGesture()
            .onChanged { v in
                guard scale > 1.02 else { return }
                offset = CGSize(width: dragStart.width + v.translation.width,
                                height: dragStart.height + v.translation.height)
            }
            .onEnded { _ in
                baseOffset = offset
                dragStart = offset
            }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let originalImage {
                    let fitted = Self.fittedSize(
                        for: originalImage.size,
                        in: geo.size
                    )
                    Image(uiImage: originalImage)
                        .interpolation(.high)
                        .antialiased(true)
                        .resizable()
                        .scaledToFit()
                        .frame(width: fitted.width, height: fitted.height)
                        .frame(width: geo.size.width, height: geo.size.height)
                } else {
                    RemoteImage(path: path, mode: .fit, maxSide: 4096)
                        .frame(width: geo.size.width, height: geo.size.height)
                }
            }
                .frame(width: geo.size.width, height: geo.size.height)
                .scaleEffect(scale)
                .offset(offset)
                .clipped()
        }
        .contentShape(Rectangle())
        .gesture(magnify)
        .simultaneousGesture(doubleTap)

        .simultaneousGesture(pan, including: scale > 1.02 ? .all : .none)
        .onChange(of: scale) { s in
            if s <= 1.02 { dragStart = .zero; baseOffset = .zero }
            else { dragStart = baseOffset }
        }
        .task(id: path) {
            originalImage = nil
            let data = await Task.detached(priority: .userInitiated) { () -> Data? in
                if let local = LocalStore.read(path), !local.isEmpty {
                    return local
                }
                guard let url = API.shared.assetURL(path) else { return nil }
                return try? await API.shared.imageData(url)
            }.value
            guard !Task.isCancelled, let data else { return }
            let decoded = await Task.detached(priority: .userInitiated) {
                UIImage(data: data)
            }.value
            guard !Task.isCancelled, let decoded else { return }
            originalImage = decoded
        }
    }

    private static func fittedSize(
        for source: CGSize,
        in viewport: CGSize
    ) -> CGSize {
        guard source.width > 0, source.height > 0,
              viewport.width > 0, viewport.height > 0 else {
            return viewport
        }
        let ratio = min(
            viewport.width / source.width,
            viewport.height / source.height
        )
        return CGSize(
            width: max(1, source.width * ratio),
            height: max(1, source.height * ratio)
        )
    }
}

private struct NativePhotoPager: UIViewControllerRepresentable {
    let paths: [String]
    let startIndex: Int
    @Binding var index: Int

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let controller = UIPageViewController(
            transitionStyle: .scroll,
            navigationOrientation: .horizontal,
            options: nil
        )
        controller.view.backgroundColor = .black
        controller.dataSource = context.coordinator
        controller.delegate = context.coordinator
        context.coordinator.reloadPages(paths)
        let initial = min(max(0, startIndex), max(0, paths.count - 1))
        context.coordinator.currentIndex = initial
        if let first = context.coordinator.page(at: initial) {
            controller.setViewControllers(
                [first],
                direction: .forward,
                animated: false
            )
        }
        DispatchQueue.main.async {
            controller.view.subviews
                .compactMap { $0 as? UIScrollView }
                .forEach {
                    $0.isPagingEnabled = true
                    $0.bounces = true
                    $0.alwaysBounceHorizontal = paths.count > 1
                    $0.alwaysBounceVertical = false
                    $0.showsHorizontalScrollIndicator = false
                    $0.showsVerticalScrollIndicator = false
                    $0.contentInsetAdjustmentBehavior = .never
                }
        }
        return controller
    }

    func updateUIViewController(
        _ controller: UIPageViewController,
        context: Context
    ) {
        context.coordinator.parent = self
        context.coordinator.reloadPages(paths)
        let target = min(max(0, index), max(0, paths.count - 1))
        guard target != context.coordinator.currentIndex,
              let page = context.coordinator.page(at: target) else {
            return
        }
        let direction: UIPageViewController.NavigationDirection =
            target >= context.coordinator.currentIndex ? .forward : .reverse
        context.coordinator.currentIndex = target
        controller.setViewControllers(
            [page],
            direction: direction,
            animated: true
        )
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource,
                             UIPageViewControllerDelegate {
        var parent: NativePhotoPager
        var currentIndex = 0
        private var paths: [String] = []
        private var pages: [Int: UIHostingController<AnyView>] = [:]
        private var pageIndexes: [ObjectIdentifier: Int] = [:]

        init(parent: NativePhotoPager) {
            self.parent = parent
        }

        func reloadPages(_ next: [String]) {
            guard next != paths else { return }
            paths = next
            pages.removeAll(keepingCapacity: true)
            pageIndexes.removeAll(keepingCapacity: true)
        }

        func page(at index: Int) -> UIHostingController<AnyView>? {
            guard paths.indices.contains(index) else { return nil }
            if let page = pages[index] { return page }
            let host = UIHostingController(
                rootView: AnyView(
                    ZStack {
                        Color.black.ignoresSafeArea()
                        ZoomableRemoteImage(path: paths[index])
                    }
                    .ignoresSafeArea()
                )
            )
            host.view.backgroundColor = .black
            pages[index] = host
            pageIndexes[ObjectIdentifier(host)] = index
            return host
        }

        private func pageIndex(_ controller: UIViewController) -> Int? {
            pageIndexes[ObjectIdentifier(controller)]
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerBefore viewController: UIViewController
        ) -> UIViewController? {
            guard let index = pageIndex(viewController) else { return nil }
            return page(at: index - 1)
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            viewControllerAfter viewController: UIViewController
        ) -> UIViewController? {
            guard let index = pageIndex(viewController) else { return nil }
            return page(at: index + 1)
        }

        func pageViewController(
            _ pageViewController: UIPageViewController,
            didFinishAnimating finished: Bool,
            previousViewControllers: [UIViewController],
            transitionCompleted completed: Bool
        ) {
            guard completed,
                  let page = pageViewController.viewControllers?
                    .compactMap({ pageIndex($0) }).first else {
                return
            }
            currentIndex = page
            parent.index = page
        }
    }
}

struct PhotoPager: View {
    let paths: [String]
    let startIndex: Int

    struct Item: Identifiable {
        let id = UUID()
        var paths: [String]
        var index: Int
    }

    var showActions: Bool = false
    var startsWithChromeVisible: Bool = false
    var autoHideChrome: Bool = true

    var onLongPress: (() -> Void)? = nil
    var onIndexChange: ((Int) -> Void)? = nil
    var onChromeVisibilityChange: ((Bool) -> Void)? = nil
    var onOpenDetails: (() -> Void)? = nil
    var onClose: () -> Void

    @EnvironmentObject private var app: AppState
    @State private var index = 0
    @State private var saved = false
    @State private var showForward = false

    @State private var shareItems: [Any] = []
    @State private var showShare = false

    @State private var chromeVisible = false
    @State private var hideChromeTask: Task<Void, Never>? = nil

    private var currentPath: String? {
        (index >= 0 && index < paths.count) ? paths[index] : nil
    }

    var body: some View {
        GeometryReader { geo in
        ZStack {

            Color.black.ignoresSafeArea()

            TabView(selection: $index) {
                ForEach(paths.indices, id: \.self) { page in
                    ZStack {
                        Color.black.ignoresSafeArea()
                        ZoomableRemoteImage(path: paths[page])
                    }
                    .ignoresSafeArea()
                    .tag(page)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .ignoresSafeArea()
            .onTapGesture {
                if showActions {
                    toggleChrome()
        } else {
            closePager()
        }
            }
            .onLongPressGesture {
                if let cb = onLongPress { cb(); return }
                save(index)
            }

            VStack(spacing: 0) {

                if showActions { topBar }
                Spacer(minLength: 0)
                if saved || (!showActions && paths.count > 1) {
                    Text(saved ? Tr("已保存到相册") : "\(index + 1) / \(paths.count)")
                        .font(pfExact(showActions ? 12.5 : 14, .medium))
                        .foregroundColor(.white.opacity(0.92))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background {
                            NativeMediaGlassSurface()
                        }
                        .padding(.bottom, showActions ? 12 : 26)
                        .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }
                if showActions {
                    actionBar
                }
            }
            .opacity(showActions && !chromeVisible ? 0 : 1)
            .allowsHitTesting(!showActions || chromeVisible)
            .animation(.easeInOut(duration: 0.2), value: chromeVisible)
        }
        .onAppear {
            index = min(max(0, startIndex), max(0, paths.count - 1))
            chromeVisible = startsWithChromeVisible
            onChromeVisibilityChange?(chromeVisible)
            if chromeVisible && autoHideChrome { scheduleChromeHide() }
        }
        .onChange(of: index) { value in
            onIndexChange?(value)
        }
        .onDisappear { hideChromeTask?.cancel() }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)

        .sheet(isPresented: $showForward) {
            if let p = currentPath {
                ForwardPickerView(items: [ForwardItem(kind: "image", content: p)]) { }
                    .environmentObject(app)
            }
        }
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
        }
    }

    private var topBar: some View {
        ZStack {
            if paths.count > 1 {
                Text("\(index + 1) / \(paths.count)")
                    .font(pfExact(15, .semibold))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                    .shadow(color: .black.opacity(0.32), radius: 5, y: 1)
                    .accessibilityLabel("\(index + 1) / \(paths.count)")
            }

            HStack(spacing: 0) {
                chromeButton("chevron.left", label: Tr("返回")) {
                    closePager()
                }
                Spacer(minLength: 0)
            }
        }
        .padding(.leading, max(10, L.safeLeft + 10))
        .padding(.trailing, max(10, L.safeRight + 10))
        .padding(.top, max(6, L.safeTop + 4))
        .padding(.bottom, 12)
        .background {
            LinearGradient(
                colors: [Color.black.opacity(0.46), Color.black.opacity(0.10), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .top)
        }
    }

    private func chromeButton(_ symbol: String,
                              label: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background { NativeMediaGlassCircleBackground() }
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(ApplePhotoGlassPressStyle())
        .accessibilityLabel(label)
    }

    private func closePager() {
        onClose()
    }

    private var actionBar: some View {
        HStack(spacing: 2) {
            barButton(Tr("转发"), "arrowshape.turn.up.right") { showForward = true }
            barButton(Tr("分享"), "square.and.arrow.up") { shareCurrent() }
            barButton(saved ? Tr("已保存") : Tr("保存"),
                      saved ? "checkmark" : "arrow.down.to.line") { save(index) }
            if let onOpenDetails {
                barButton(Tr("阅读模式"), "info.circle") {
                    onOpenDetails()
                }
            }
        }
        .padding(.horizontal, 6)
        .frame(height: 54)
        .background {
            NativeMediaGlassSurface()
        }
        .frame(maxWidth: onOpenDetails == nil ? 278 : 350)
        .padding(.leading, max(20, L.safeLeft + 20))
        .padding(.trailing, max(20, L.safeRight + 20))
        .padding(.bottom, max(10, L.safeBottom + 4))
        .background(alignment: .bottom) {
            LinearGradient(
                colors: [.clear, Color.black.opacity(0.24)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private func barButton(_ title: String, _ icon: String, _ tap: @escaping () -> Void) -> some View {
        Button(action: tap) {
            Image(systemName: icon)
                .font(.system(size: 19.5, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(ApplePhotoGlassPressStyle())
        .accessibilityLabel(title)
    }

    private func toggleChrome() {
        hideChromeTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            chromeVisible.toggle()
        }
        onChromeVisibilityChange?(chromeVisible)
        if chromeVisible { scheduleChromeHide() }
    }

    private func revealChrome() {
        guard showActions, autoHideChrome else { return }
        withAnimation(.easeInOut(duration: 0.18)) {
            chromeVisible = true
        }
        onChromeVisibilityChange?(true)
        scheduleChromeHide()
    }

    private func scheduleChromeHide() {
        hideChromeTask?.cancel()
        guard showActions else { return }
        hideChromeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.24)) {
                chromeVisible = false
            }
            onChromeVisibilityChange?(false)
        }
    }

    private func save(_ i: Int) {
        guard i >= 0, i < paths.count else { return }
        let path = paths[i]
        Task {
            var data = LocalStore.read(path)
            if data == nil, let url = API.shared.assetURL(path) {
                data = try? await API.shared.imageData(url)
            }
            guard let img = data.flatMap(UIImage.init(data:))
                    ?? ImageStore.shared.getBestAvailable(path) else { return }
            UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
            saved = true
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            saved = false
        }
    }

    private func shareCurrent() {
        guard let path = currentPath else { return }
        Task {
            var items: [Any] = []

            var data = LocalStore.read(path)
            if data == nil, let url = API.shared.assetURL(path) {
                data = try? await API.shared.imageData(url)
            }
            if let d = data, !d.isEmpty {
                let ext = (path as NSString).pathExtension.isEmpty ? "jpg" : (path as NSString).pathExtension
                let f = FileManager.default.temporaryDirectory
                    .appendingPathComponent("share-\(UUID().uuidString).\(ext)")
                if (try? d.write(to: f)) != nil { items = [f] }
            }
            if items.isEmpty,
               let img = ImageStore.shared.get(path)
                    ?? ImageStore.shared.getBestAvailable(path) {
                items = [img]
            }
            if items.isEmpty, let url = API.shared.assetURL(path) { items = [url] }
            guard !items.isEmpty else {
                app.show(Tr("这张图暂时分享不了，先保存到相册再发"))
                return
            }
            shareItems = items
            showShare = true
        }
    }
}

struct ApplePhotoGlassPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? 0.92 : 1
            )
            .opacity(configuration.isPressed ? 0.78 : 1)
            .animation(
                configuration.isPressed
                    ? .easeOut(duration: 0.07)
                    : .interactiveSpring(
                        response: 0.30,
                        dampingFraction: 0.70,
                        blendDuration: 0.03
                    ),
                value: configuration.isPressed
            )
    }
}

enum LoginTheme {
    static let loginGreen = Color(hex: 0x07C160)
    static let seaBlue = Color(hex: 0x0A84FF)
    static let lightCanvas = Color(hex: 0xF6F2EA)
    static let darkCanvas = Color(hex: 0x151517)

    static var accent = LoginTheme.loginGreen
    static var accent2 = LoginTheme.seaBlue
    static var disabledAccent = LoginTheme.loginGreen.opacity(0.34)
    static var disabledGray = Color(hexString: "#C7C7CC")
    static var text: Color? = nil
    static var sub: Color? = nil

    static var darkText: Color? = nil
    static var pageBg: Color? = LoginTheme.lightCanvas

    static var card: Color? = nil

    static var darkBg: Color? = LoginTheme.darkCanvas
    static var darkCard: Color? = Color(hex: 0x1C1C1E)

    static func ink(_ scheme: ColorScheme) -> Color {
        if scheme == .dark, let d = darkText { return d }
        if let t = text { return t }
        return Color.primary
    }

    static func bg(_ scheme: ColorScheme) -> Color {
        if scheme == .dark, let d = darkBg { return d }
        if let b = pageBg { return b }
        return Color(.systemBackground)
    }

    static func cardBg(_ scheme: ColorScheme) -> Color {
        if scheme == .dark, let d = darkCard { return d }
        if let c = card { return c }
        return scheme == .dark ? Color(hex: 0x1C1C1E) : Color.white
    }

    static func onBg(_ scheme: ColorScheme) -> Color {
        if scheme == .dark && darkBg != nil { return inkSub(scheme) }
        if pageBg != nil { return .white }
        return ink(scheme)
    }

    static func onBgSub(_ scheme: ColorScheme) -> Color {
        if scheme == .dark && darkBg != nil { return inkSub(scheme) }
        if pageBg != nil { return Color.white.opacity(0.82) }
        return inkSub(scheme)
    }

    static func inkSub(_ scheme: ColorScheme) -> Color {
        if let s = sub { return s }
        if text != nil || darkText != nil { return ink(scheme).opacity(0.62) }
        return Color.secondary
    }

    static var bgImage = ""

    static var terms = ""
    static var privacy = ""

    static func text(kind: Int) -> String {
        let custom = (kind == 0 ? terms : privacy).trimmingCharacters(in: .whitespacesAndNewlines)
        if !custom.isEmpty { return custom }
        return kind == 0
            ? "1. 本应用是自建的即时通讯软件，账号与数据都保存在你自己的服务器上。\n2. 请勿传播违法违规内容；一经发现，管理员有权封禁账号。\n3. 你的资料仅用于本应用内展示，不会提供给第三方。\n4. 修改密码后，之前的登录令牌会立即失效。"
            : "1. 我们只收集昵称、头像、地区、个性签名和你主动发送的消息与图片。\n2. 这些信息仅用于在本应用内展示和在你的设备之间同步。\n3. 全部保存在你自己的服务器上，不会上传到第三方服务。\n4. 你可以随时修改资料、清空聊天记录，或让管理员删除账号。"
    }

    static func apply(_ b: BrandInfo?) {
        guard let l = b?.login else { return }
        bgImage = l.bgImage ?? ""
        terms = l.terms ?? ""
        privacy = l.privacy ?? ""
    }
}

enum TransferTheme {
    static var accent: Color { LoginTheme.accent2 }
    static var success: Color { Color(hexString: "#34C759") }
}

struct SavedAccount: Codable, Identifiable, Hashable {
    var username: String
    var nickname: String
    var avatar: String
    var id: String { username }
}

enum AccountStore {
    private static let listKey = "chris.accounts"
    static let maxCount = 5

    static func load() -> [SavedAccount] {
        guard let raw = UserDefaults.standard.string(forKey: listKey),
              let data = raw.data(using: .utf8),
              let list = try? JSONDecoder().decode([SavedAccount].self, from: data) else { return [] }
        return Array(list.prefix(maxCount))
    }

    static func saveList(_ list: [SavedAccount]) {
        let trimmed = Array(list.prefix(maxCount))
        if let data = try? JSONEncoder().encode(trimmed), let s = String(data: data, encoding: .utf8) {
            UserDefaults.standard.set(s, forKey: listKey)
        }
    }

    @discardableResult
    static func upsert(username: String, nickname: String, avatar: String, token: String) -> [SavedAccount] {
        var list = load().filter { $0.username != username }
        list.insert(SavedAccount(username: username, nickname: nickname, avatar: avatar), at: 0)
        saveList(list)
        if !token.isEmpty { Keychain.set(token, for: "token." + username) }
        return Array(list.prefix(maxCount))
    }

    static func token(for username: String) -> String {
        return Keychain.get("token." + username) ?? ""
    }

    /// 用户修改星言号后，本机账号列表和钥匙串必须一起迁移；
    /// 否则旧星言号会留在切号页，新星言号又可能找不到原登录态。
    @discardableResult
    static func rename(from oldUsername: String, to newUsername: String,
                       nickname: String, avatar: String, token: String) -> [SavedAccount] {
        let old = oldUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        let new = newUsername.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !new.isEmpty else { return load() }

        let previousToken = old.isEmpty ? "" : tokenFor(old)
        var list = load().filter {
            $0.username.caseInsensitiveCompare(old) != .orderedSame &&
            $0.username.caseInsensitiveCompare(new) != .orderedSame
        }
        list.insert(SavedAccount(username: new, nickname: nickname, avatar: avatar), at: 0)
        saveList(list)

        if !old.isEmpty, old.caseInsensitiveCompare(new) != .orderedSame {
            Keychain.remove("token." + old)
            UserDefaults.standard.removeObject(forKey: "chris.lastUserJSON." + old.lowercased())
        }
        let migratedToken = token.isEmpty ? previousToken : token
        if !migratedToken.isEmpty {
            Keychain.set(migratedToken, for: "token." + new)
        }
        return Array(list.prefix(maxCount))
    }

    private static func tokenFor(_ username: String) -> String {
        Keychain.get("token." + username) ?? ""
    }

    static func remove(username: String) {
        saveList(load().filter { $0.username != username })
        Keychain.remove("token." + username)
    }
}

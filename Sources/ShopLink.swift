import SwiftUI
import SafariServices
import UIKit

struct ShopLinkPrice: Hashable {
    var price: String
    var off: String
    var tag: String
}

struct ShopLink: Hashable {
    var title: String
    var sub: String
    var url: String
    var scheme: String

    var image: String

    var meta: String
    var reviews: String
    var prices: [ShopLinkPrice]

    var rich: Bool { !meta.isEmpty || !prices.isEmpty }
    var displayHost: String {
        for raw in [url, scheme] where !raw.isEmpty {
            let candidate = raw.contains("://") ? raw : "https://" + raw
            guard let host = URL(string: candidate)?.host?.lowercased(),
                  !host.isEmpty else { continue }
            return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        }
        return ""
    }

    var visibleSubtitle: String {
        let value = sub.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? displayHost : value
    }

    var footerTitle: String {
        displayHost.isEmpty ? Tr("网页链接") : displayHost
    }

    init?(json: String) {
        guard let d = json.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        title = (o["title"] as? String) ?? "打开"
        sub = (o["sub"] as? String) ?? ""
        url = (o["url"] as? String) ?? ""
        scheme = (o["scheme"] as? String) ?? ""
        image = (o["image"] as? String) ?? ""
        meta = (o["meta"] as? String) ?? ""
        reviews = (o["reviews"] as? String) ?? ""
        prices = ((o["prices"] as? [[String: Any]]) ?? []).prefix(3).map { p in
            ShopLinkPrice(price: String(describing: p["price"] ?? ""),
                          off: (p["off"] as? String) ?? "",
                          tag: (p["tag"] as? String) ?? "")
        }
        if url.isEmpty && scheme.isEmpty { return nil }
    }
}

enum ExternalLinkRouter {
    private static let systemHosts = [
        "hellobike.com", "hellobike.cn", "haluo.com", "mobike.com",
        "didi.cn", "didiglobal.com", "limebike.com"
    ]
    private static let checkoutHosts = [
        "jd.com", "jingdong.com", "meituan.com", "meituan.net",
        "dianping.com"
    ]
    private static let checkoutSchemes: Set<String> = [
        "openapp.jdmobile", "openapp.jdpingou", "imeituan",
        "dianping", "taobao", "tmall", "pinduoduo"
    ]

    static func prefersSystem(_ url: URL) -> Bool {
        guard ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
              let host = url.host?.lowercased(), !host.isEmpty else { return false }
        return systemHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    static func prefersNativeCheckout(
        _ url: URL,
        source: URL? = nil
    ) -> Bool {
        let scheme = url.scheme?.lowercased() ?? ""
        if checkoutSchemes.contains(scheme) {
            guard let source,
                  let sourceHost = source.host?.lowercased() else {
                return false
            }
            return checkoutHosts.contains {
                sourceHost == $0 || sourceHost.hasSuffix("." + $0)
            }
        }
        guard scheme == "http" || scheme == "https",
              let host = url.host?.lowercased() else { return false }
        let onCheckoutHost = checkoutHosts.contains {
            host == $0 || host.hasSuffix("." + $0)
        }
        guard onCheckoutHost else { return false }
        let path = url.path.lowercased()
        let checkoutPath = [
            "/checkout", "/cashier", "/payment", "/pay/",
            "/order/create", "/order/submit", "/trade/", "/settle"
        ].contains { path.contains($0) }
        let checkoutSubdomain = [
            "pay.", "cashier.", "checkout.", "trade."
        ].contains { host.hasPrefix($0) }
        return checkoutPath || checkoutSubdomain
    }

    @MainActor
    static func openIfNeeded(_ url: URL) -> Bool {
        guard prefersSystem(url) else { return false }
        UIApplication.shared.open(url)
        return true
    }

    @MainActor
    static func openWithFallback(
        _ url: URL,
        onFailure: @escaping @MainActor (URL) -> Void
    ) {
        guard prefersSystem(url) || prefersNativeCheckout(url) else {
            onFailure(url)
            return
        }
        UIApplication.shared.open(url, options: [:]) { opened in
            guard !opened else { return }
            Task { @MainActor in onFailure(url) }
        }
    }
}

@MainActor
enum ShopOpener {
    static func open(_ link: ShopLink, inApp: @escaping (URL) -> Void) {
        if let web = URL(string: link.url),
           ["http", "https"].contains(web.scheme?.lowercased() ?? "") {
            if ExternalLinkRouter.prefersNativeCheckout(web) {
                UIApplication.shared.open(web)
            } else {
                inApp(web)
            }
            return
        }
        if !link.scheme.isEmpty, let u = URL(string: link.scheme), UIApplication.shared.canOpenURL(u) {
            UIApplication.shared.open(u)
            return
        }
        if let u = URL(string: link.url) {
            ExternalLinkRouter.openWithFallback(u, onFailure: inApp)
        }
    }
}

struct SafariSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let cfg = SFSafariViewController.Configuration()
        cfg.entersReaderIfAvailable = false
        let vc = SFSafariViewController(url: url, configuration: cfg)
        vc.preferredControlTintColor = UIColor(red: 0.34, green: 0.42, blue: 0.58, alpha: 1)
        return vc
    }

    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) { }
}

struct WebURL: Identifiable {
    let id = UUID()
    var url: URL
}

struct ShopLinkCard: View {
    let link: ShopLink
    var mine: Bool = false
    var showTail: Bool = false
    var onTap: () -> Void
    private let linkAccent = Color.dyn(0x0056D6, 0x8FD3FF)

    var body: some View {
        Button(action: onTap) {
            if link.rich { richBody } else { simpleBody }
        }
        .buttonStyle(.plain)
    }

    private var richBody: some View {
        WeChatMessageCard(mine: mine, showTail: showTail) {
            HStack(alignment: .top, spacing: 12) {
                RemoteImage(path: link.image, mode: .fill, maxSide: 360)
                    .frame(width: 82, height: 82)
                    .clipShape(RoundedRectangle(cornerRadius: ChatMessageSurface.mediaRadius,
                                               style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(link.title)
                        .font(pfStyled(size: 16, weight: .semibold))
                        .foregroundColor(C.bubbleText)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if !link.meta.isEmpty {
                        Text(link.meta)
                            .font(pfStyled(size: 12.5))
                            .foregroundColor(C.subLabel)
                            .lineLimit(1)
                    }
                    if !link.visibleSubtitle.isEmpty,
                       link.visibleSubtitle != link.meta {
                        Text(link.visibleSubtitle)
                            .font(pfStyled(size: 11.5, weight: .medium))
                            .foregroundColor(linkAccent)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    if !link.reviews.isEmpty {
                        Text(link.reviews)
                            .font(pfStyled(size: 12.5))
                            .foregroundColor(C.subLabel)
                            .lineLimit(1)
                    }
                    ForEach(link.prices.indices, id: \.self) { i in
                        let p = link.prices[i]
                        HStack(spacing: 4) {
                            Text("团")
                                .font(pf(10, .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 3)
                                .padding(.vertical, 1)
                                .background(RoundedRectangle(cornerRadius: 3, style: .continuous).fill(C.red))
                            Text("¥" + p.price)
                                .font(pf(15, .semibold))
                                .foregroundColor(C.red)
                            if !p.off.isEmpty {
                                Text(p.off).font(pf(11.5)).foregroundColor(C.subLabel)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
            }

            Rectangle()
                .fill(Color.primary.opacity(0.065))
                .frame(height: 0.5)
                .padding(.vertical, 10)

            WeChatMessageCardFooter(symbol: "link",
                                    title: link.footerTitle,
                                    trailing: Tr("打开"))
        }
    }

    private var simpleBody: some View {
        WeChatMessageCard(mine: mine, showTail: showTail) {
            HStack(spacing: 12) {

                if !link.image.isEmpty {
                    RemoteImage(path: link.image, mode: .fill, maxSide: 240)
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: ChatMessageSurface.mediaRadius,
                                                   style: .continuous))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: ChatMessageSurface.mediaRadius,
                                         style: .continuous)
                            .fill(Color(hexString: "#FF5000"))
                        Text("淘")
                            .font(pf(16, .semibold))
                            .foregroundColor(.white)
                    }
                    .frame(width: 56, height: 56)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(link.title)
                        .font(pfStyled(size: 16, weight: .semibold))
                        .foregroundColor(C.bubbleText)
                        .lineLimit(2)
                    Text(link.visibleSubtitle)
                        .font(pfStyled(size: 12.5))
                        .foregroundColor(C.subLabel)
                        .lineLimit(2)
                }
                Spacer(minLength: 6)
            }

            Rectangle()
                .fill(Color.primary.opacity(0.065))
                .frame(height: 0.5)
                .padding(.vertical, 10)

            WeChatMessageCardFooter(symbol: "link",
                                    title: link.footerTitle,
                                    trailing: Tr("打开"))
        }
    }
}

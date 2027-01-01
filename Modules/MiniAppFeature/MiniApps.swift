// XingyanMiniAppFeature owns the lightweight catalog, share contract and
// on-demand WKWebView runtime. The host app talks to it through one adapter.
import Foundation
import SwiftUI
import WebKit
import UIKit

public struct MiniApp: Codable, Identifiable, Hashable {
    public var id: String
    public var name: String
    public var desc: String?
    public var icon: String?
    public var kind: String?
    public var url: String
    public var color: String?

    public var cover: String?

    public var group: String?

    public var action: String?

    public var category: String? = nil

    public var capabilities: [String]? = nil
    public var provider: String? = nil
    public var featured: Bool? = nil
    public var version: String? = nil
    public var permissions: [String]? = nil
    public var runtime: String? = nil

    public init(id: String,
                name: String,
                desc: String? = nil,
                icon: String? = nil,
                kind: String? = nil,
                url: String,
                color: String? = nil,
                cover: String? = nil,
                group: String? = nil,
                action: String? = nil,
                category: String? = nil,
                capabilities: [String]? = nil,
                provider: String? = nil,
                featured: Bool? = nil,
                version: String? = nil,
                permissions: [String]? = nil,
                runtime: String? = nil) {
        self.id = id
        self.name = name
        self.desc = desc
        self.icon = icon
        self.kind = kind
        self.url = url
        self.color = color
        self.cover = cover
        self.group = group
        self.action = action
        self.category = category
        self.capabilities = capabilities
        self.provider = provider
        self.featured = featured
        self.version = version
        self.permissions = permissions
        self.runtime = runtime
    }

    public var isGame: Bool { (kind ?? "") == "game" }
    public var iconText: String { (icon?.isEmpty == false) ? icon! : (isGame ? "🕹️" : "🧩") }
    public var actionText: String { (action?.isEmpty == false) ? action! : "立即玩" }
    public var groupText: String { (group?.isEmpty == false) ? group! : "推荐小游戏" }
    public var preferredRuntime: String {
        let raw = (runtime ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.lowercased() == "native" ? "native" : "web"
    }
}

public struct MiniAppCatalogPage: Codable {
    public var items: [MiniApp]
    public var total: Int
    public var page: Int
    public var pageSize: Int
    public var hasMore: Bool
    public var categoryCounts: [String: Int]?

    private enum CodingKeys: String, CodingKey {
        case items, total, page, pageSize, hasMore, categoryCounts
    }

    public init(items: [MiniApp] = [],
                total: Int = 0,
                page: Int = 1,
                pageSize: Int = 60,
                hasMore: Bool = false,
                categoryCounts: [String: Int]? = nil) {
        self.items = items
        self.total = total
        self.page = page
        self.pageSize = pageSize
        self.hasMore = hasMore
        self.categoryCounts = categoryCounts
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let items = try container.decodeIfPresent(
            [MiniApp].self,
            forKey: .items
        ) ?? []
        self.items = items
        self.total = try container.decodeIfPresent(
            Int.self,
            forKey: .total
        ) ?? items.count
        self.page = try container.decodeIfPresent(
            Int.self,
            forKey: .page
        ) ?? 1
        self.pageSize = try container.decodeIfPresent(
            Int.self,
            forKey: .pageSize
        ) ?? max(1, items.count)
        self.hasMore = try container.decodeIfPresent(
            Bool.self,
            forKey: .hasMore
        ) ?? false
        self.categoryCounts = try container.decodeIfPresent(
            [String: Int].self,
            forKey: .categoryCounts
        )
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(items, forKey: .items)
        try container.encode(total, forKey: .total)
        try container.encode(page, forKey: .page)
        try container.encode(pageSize, forKey: .pageSize)
        try container.encode(hasMore, forKey: .hasMore)
        try container.encodeIfPresent(categoryCounts, forKey: .categoryCounts)
    }
}

public enum MiniAppRecentStore {
    public static let key = "mini.recent"
    private static let itemsKey = "mini.recent.items"

    public static var ids: [String] {
        UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    public static func record(_ id: String) {
        var next = ids.filter { $0 != id }
        next.insert(id, at: 0)
        UserDefaults.standard.set(Array(next.prefix(8)), forKey: key)
    }

    public static func record(_ app: MiniApp) {
        record(app.id)
        var current = items
        current.removeAll { $0.id == app.id }
        current.insert(app, at: 0)
        if let data = try? JSONEncoder().encode(Array(current.prefix(8))) {
            UserDefaults.standard.set(data, forKey: itemsKey)
        }
    }

    public static var items: [MiniApp] {
        guard let data = UserDefaults.standard.data(forKey: itemsKey),
              let list = try? JSONDecoder().decode([MiniApp].self, from: data) else {
            return []
        }
        let allowed = Set(ids)
        return list.filter { allowed.contains($0.id) }
    }
}

public struct MiniAppArtwork: View {
    let app: MiniApp
    var preferIcon = false
    var emojiSize: CGFloat = 22

    public init(app: MiniApp,
                preferIcon: Bool = false,
                emojiSize: CGFloat = 22) {
        self.app = app
        self.preferIcon = preferIcon
        self.emojiSize = emojiSize
    }

    private var iconReference: String? {
        let raw = (app.icon ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else { return nil }
        if raw.hasPrefix("http://") || raw.hasPrefix("https://")
            || raw.hasPrefix("data:") || raw.hasPrefix("/")
            || raw.contains("/uploads/")
            || (raw.contains(".") && !raw.contains(" ")) {
            return raw
        }
        return nil
    }

    private var coverReference: String? {
        let raw = (app.cover ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? nil : raw
    }

    private var reference: String? {
        preferIcon ? (iconReference ?? coverReference) : (coverReference ?? iconReference)
    }

    public var body: some View {
        if let reference {
            RemoteImage(path: reference, mode: .fill, maxSide: 1200)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
        } else {
            Text(app.iconText)
                .font(pfStyled(size: emojiSize))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct MiniAppCapabilityCategory: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let symbol: String
    let tint: Color
    let examples: [String]

    static let all: [MiniAppCapabilityCategory] = [
        .init(id: "retail", title: "电商零售", subtitle: "商城与品牌", symbol: "bag.fill", tint: Color(hex: 0xFF6B4A),
              examples: ["综合商城", "品牌商城", "会员商城", "拼团", "二手交易"]),
        .init(id: "food", title: "餐饮服务", subtitle: "点餐外卖", symbol: "fork.knife", tint: Color(hex: 0xFF8A1F),
              examples: ["扫码点餐", "外卖", "排队取号", "订座", "团购套餐"]),
        .init(id: "life", title: "生活服务", subtitle: "到家与缴费", symbol: "house.fill", tint: Color(hex: 0x2E9E5B),
              examples: ["家政", "维修", "搬家", "洗衣", "水电燃气"]),
        .init(id: "beauty", title: "美容健康", subtitle: "到店与健身", symbol: "heart.fill", tint: Color(hex: 0xEC5B86),
              examples: ["美发", "美甲", "美容", "健身", "瑜伽"]),
        .init(id: "medical", title: "医疗医药", subtitle: "挂号问诊", symbol: "cross.case.fill", tint: Color(hex: 0xE5484D),
              examples: ["医院挂号", "在线问诊", "报告查询", "疫苗预约", "药品配送"]),
        .init(id: "travel", title: "旅游出行", subtitle: "酒店与交通", symbol: "airplane", tint: Color(hex: 0x2F73C9),
              examples: ["酒店", "民宿", "机票", "火车票", "打车"]),
        .init(id: "tickets", title: "文娱票务", subtitle: "电影与演出", symbol: "ticket.fill", tint: Color(hex: 0x8B5CF6),
              examples: ["电影票", "演出票", "展览", "KTV", "体育赛事"]),
        .init(id: "education", title: "教育培训", subtitle: "课程与校园", symbol: "graduationcap.fill", tint: Color(hex: 0x0EA5A4),
              examples: ["课程购买", "在线学习", "考试报名", "作业", "校园服务"]),
        .init(id: "property", title: "房产服务", subtitle: "租房与物业", symbol: "building.2.fill", tint: Color(hex: 0x7C8798),
              examples: ["新房", "二手房", "租房", "物业缴费", "社区报修"]),
        .init(id: "auto", title: "汽车服务", subtitle: "养车与出行", symbol: "car.fill", tint: Color(hex: 0x3978D4),
              examples: ["4S店", "洗车", "保养", "驾校", "停车"]),
        .init(id: "gov", title: "政务民生", subtitle: "办事与社保", symbol: "building.columns.fill", tint: Color(hex: 0xD64B45),
              examples: ["政务办事", "社保", "公积金", "税务", "社区登记"]),
        .init(id: "finance", title: "金融保险", subtitle: "银行与保险", symbol: "creditcard.fill", tint: Color(hex: 0xC58A21),
              examples: ["银行", "保险", "信用卡", "基金", "理财"]),
        .init(id: "delivery", title: "快递物流", subtitle: "寄件与查件", symbol: "shippingbox.fill", tint: Color(hex: 0xB27042),
              examples: ["寄件", "查件", "驿站", "同城配送", "货运"]),
        .init(id: "enterprise", title: "企业服务", subtitle: "办公与经营", symbol: "briefcase.fill", tint: Color(hex: 0x596579),
              examples: ["招聘", "打卡", "审批", "CRM", "进销存"]),
        .init(id: "content", title: "内容资讯", subtitle: "新闻与社区", symbol: "newspaper.fill", tint: Color(hex: 0x4D7CFE),
              examples: ["新闻", "视频", "社区", "论坛", "知识付费"]),
        .init(id: "tools", title: "工具效率", subtitle: "扫描与转换", symbol: "wrench.and.screwdriver.fill", tint: Color(hex: 0x64748B),
              examples: ["翻译", "OCR", "扫描", "PDF", "记账"]),
        .init(id: "social", title: "社交互动", subtitle: "报名与投票", symbol: "person.3.fill", tint: Color(hex: 0x14A38B),
              examples: ["投票", "报名", "问卷", "抽奖", "活动签到"]),
        .init(id: "games", title: "娱乐游戏", subtitle: "小游戏", symbol: "gamecontroller.fill", tint: Color(hex: 0x7A45D6),
              examples: ["休闲游戏", "答题", "互动游戏", "抽奖", "虚拟宠物"]),
        .init(id: "member", title: "会员营销", subtitle: "卡券与积分", symbol: "crown.fill", tint: Color(hex: 0xD9A326),
              examples: ["会员卡", "积分", "优惠券", "储值", "秒杀"]),
        .init(id: "local", title: "本地门店", subtitle: "到店与核销", symbol: "storefront.fill", tint: Color(hex: 0x0F9D75),
              examples: ["门店展示", "预约到店", "扫码点单", "员工核销", "附近门店"]),
        .init(id: "campus", title: "教育校园", subtitle: "校园生活", symbol: "book.closed.fill", tint: Color(hex: 0x3A7BD5),
              examples: ["校园卡", "课表", "成绩", "缴费", "社团活动"]),
        .init(id: "public", title: "公共服务", subtitle: "场馆与公告", symbol: "mappin.and.ellipse", tint: Color(hex: 0x4B7F8C),
              examples: ["停车缴费", "景区导览", "场馆预约", "图书馆", "社区公告"]),
        .init(id: "agriculture", title: "农业产业", subtitle: "农产品与供应链", symbol: "leaf.fill", tint: Color(hex: 0x4D9B43),
              examples: ["农产品商城", "认养", "溯源", "农资", "批发"]),
        .init(id: "live", title: "直播内容", subtitle: "直播与带货", symbol: "dot.radiowaves.left.and.right", tint: Color(hex: 0xE23D6D),
              examples: ["商品直播", "短视频", "内容种草", "课程直播", "互动直播"])
    ]
}

public struct MiniAppShare: Decodable {
    public var id: String
    public var name: String
    public var desc: String?
    public var icon: String?
    public var kind: String?
    public var url: String
    public var cover: String?
    public var action: String?

    public var asApp: MiniApp {
        MiniApp(id: id, name: name, desc: desc, icon: icon, kind: kind, url: url,
                color: nil, cover: cover, group: nil, action: action)
    }
    public var isGame: Bool { (kind ?? "") == "game" }

    public init?(json: String) {
        guard let d = json.data(using: .utf8),
              let o = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return nil }
        let name = (o["name"] as? String) ?? ""
        let url = (o["url"] as? String) ?? ""
        guard !name.isEmpty, !url.isEmpty else { return nil }
        self.id = (o["id"] as? String) ?? ""
        self.name = name
        self.desc = o["desc"] as? String
        self.icon = o["icon"] as? String
        self.kind = o["kind"] as? String
        self.url = url
        self.cover = o["cover"] as? String
        self.action = o["action"] as? String
    }
}

public struct MiniAppCardBubble: View {
    let info: MiniAppShare
    var mine: Bool = false
    var showTail: Bool = false
    var onOpen: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    public init(info: MiniAppShare,
                mine: Bool = false,
                showTail: Bool = false,
                onOpen: @escaping () -> Void) {
        self.info = info
        self.mine = mine
        self.showTail = showTail
        self.onOpen = onOpen
    }

    public var body: some View {
        Button(action: onOpen) {
            VStack(spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    MiniAppArtwork(
                        app: info.asApp,
                        preferIcon: false,
                        emojiSize: 24
                    )
                    .frame(width: 48, height: 48)
                    .background(Color(uiColor: .tertiarySystemFill))
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(
                                Color.primary.opacity(0.07),
                                lineWidth: 0.6
                            )
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline, spacing: 7) {
                            Text(info.name)
                                .font(pfStyled(size: 16, weight: .semibold))
                                .foregroundStyle(Color.primary)
                                .lineLimit(2)
                                .layoutPriority(1)
                            Text(info.isGame ? Tr("小游戏") : Tr("小程序"))
                                .font(pfStyled(size: 9.5, weight: .semibold))
                                .foregroundStyle(Color.secondary)
                                .padding(.horizontal, 6)
                                .frame(height: 18)
                                .background(
                                    Color.primary.opacity(0.055),
                                    in: Capsule(style: .continuous)
                                )
                                .fixedSize()
                        }
                        Text(
                            info.desc?.isEmpty == false
                                ? info.desc!
                                : (info.isGame ? Tr("点开就能玩") : Tr("点开即可使用"))
                        )
                        .font(pfStyled(size: 12.5))
                        .foregroundStyle(Color.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)

                    ZStack {
                        Circle()
                            .fill(Color.primary.opacity(0.045))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.secondary.opacity(0.8))
                    }
                    .frame(width: 24, height: 24)
                    .padding(.top, 1)
                }

                Rectangle()
                    .fill(Color.primary.opacity(0.065))
                    .frame(height: 0.5)
                    .padding(.vertical, 9)

                HStack(spacing: 7) {
                    Image(
                        systemName: info.isGame
                            ? "gamecontroller.fill"
                            : "square.grid.2x2.fill"
                    )
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color.secondary)
                    .frame(width: 20, height: 20)
                    .background(
                        Color.primary.opacity(0.05),
                        in: RoundedRectangle(
                            cornerRadius: 6,
                            style: .continuous
                        )
                    )

                    Text(info.isGame ? Tr("小游戏") : Tr("小程序"))
                        .font(pfStyled(size: 11.5, weight: .medium))
                        .foregroundStyle(Color.secondary)

                    Spacer(minLength: 6)

                    Text(Tr("打开"))
                        .font(pfStyled(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(Color.accentColor.opacity(0.86))
                }
            }
            .padding(12)
            .frame(width: cardWidth, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemGroupedBackground))
                    .overlay {
                        RoundedRectangle(
                            cornerRadius: 14,
                            style: .continuous
                        )
                        .stroke(Color.primary.opacity(0.075), lineWidth: 0.6)
                    }
            }
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.18 : 0.05),
                radius: 8,
                y: 3
            )
        }
        .buttonStyle(MiniAppAppleCardPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(info.name), \(info.isGame ? Tr("小游戏") : Tr("小程序")), \(Tr("打开"))"
        )
    }

    private var cardWidth: CGFloat {
        min(252, max(228, UIScreen.main.bounds.width * 0.64))
    }
}

private struct MiniAppAppleCardPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(
                configuration.isPressed && !reduceMotion ? 0.986 : 1
            )
            .opacity(configuration.isPressed ? 0.90 : 1)
            .animation(
                configuration.isPressed
                    ? .easeOut(duration: 0.08)
                    : .interactiveSpring(
                        response: 0.28,
                        dampingFraction: 0.82,
                        blendDuration: 0.03
                    ),
                value: configuration.isPressed
            )
    }
}

public struct MiniAppCatalogView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var items: [MiniApp] = []
    @State private var loading = true
    @State private var loadingMore = false
    @State private var search = ""
    @State private var category = ""
    @State private var favoriteIds: Set<String> = []
    @State private var favoriteItems: [MiniApp] = []
    @State private var recentItems: [MiniApp] = []
    @State private var totalCount = 0
    @State private var nextPage = 2
    @State private var hasMore = false
    @State private var categoryCounts: [String: Int] = [:]
    @State private var requestGeneration = 0

    var modal: Bool = false
    var hidesLandscapeBack: Bool = false

    public init(
        modal: Bool = false,
        hidesLandscapeBack: Bool = false
    ) {
        self.modal = modal
        self.hidesLandscapeBack = hidesLandscapeBack
    }

    private let favKey = "mini.favorites"
    private let favItemsKey = "mini.favorites.items"
    private let pageSize = 60

    public var body: some View {
        List {
            if loading {
                Section {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text(Tr("正在加载…"))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 72)
                }
            } else {
                if search.isEmpty && category.isEmpty && !recentItems.isEmpty {
                    Section(header: Text(Tr("最近使用"))) {
                        ForEach(recentItems) { item in
                            appRow(item)
                        }
                    }
                }

                if search.isEmpty && category.isEmpty && !favoriteItems.isEmpty {
                    Section(header: Text(Tr("我的收藏"))) {
                        ForEach(favoriteItems) { item in
                            appRow(item)
                        }
                    }
                }

                Section(header: catalogSectionHeader) {
                    if items.isEmpty {
                        emptyServiceRow
                    } else {
                        ForEach(items) { item in
                            appRow(item)
                                .onAppear { loadMoreIfNeeded(item) }
                        }
                        if loadingMore {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text(Tr("正在加载更多…"))
                                    .font(pfStyled(size: 13))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                    }
                }

                if search.isEmpty && category.isEmpty {
                    Section {
                        NavigationLink {
                            MiniAppCategoryListView(
                                counts: categoryCounts,
                                total: totalCount,
                                selection: $category
                            )
                        } label: {
                            Label(Tr("浏览全部服务类目"), systemImage: "square.grid.2x2")
                        }
                    } footer: {
                        Text(Tr("后台新增的小程序会自动归入对应类目，不用重新出包。"))
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable { await reloadCatalog() }
        .navigationTitle(Tr("小程序"))
        .navigationBarTitleDisplayMode(.large)
        .navigationBarBackButtonHidden(hidesLandscapeBack)
        .searchable(
            text: $search,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text(Tr("搜索小程序、服务或能力"))
        )
        .toolbar(.visible, for: .navigationBar)
        .toolbar {
            if modal && !hidesLandscapeBack {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .medium))
                    }
                    .accessibilityLabel(Tr("返回"))
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                categoryMenu
            }
        }
        .hidesTabBar()
        .task(id: "\(category)|\(search)") {
            loadPinned()
            MiniAppRuntimeWarmup.warm()
            if !search.isEmpty {
                try? await Task.sleep(nanoseconds: 220_000_000)
                guard !Task.isCancelled else { return }
            }
            await reloadCatalog()
        }
    }

    private var catalogSectionHeader: some View {
        HStack {
            Text(categoryTitle)
            Spacer(minLength: 8)
            if !loading && totalCount > 0 {
                Text("\(totalCount) \(Tr("项"))")
                    .font(pfStyled(size: 12))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }

    private var categoryMenu: some View {
        Menu {
            Button {
                category = ""
                search = ""
            } label: {
                if category.isEmpty {
                    Label(Tr("全部服务"), systemImage: "checkmark")
                } else {
                    Text(Tr("全部服务"))
                }
            }
            Divider()
            ForEach(MiniAppCapabilityCategory.all) { item in
                Button {
                    category = item.id
                    search = ""
                } label: {
                    if category == item.id {
                        Label(Tr(item.title), systemImage: "checkmark")
                    } else {
                        Text(Tr(item.title))
                    }
                }
            }
        } label: {
            Image(systemName: category.isEmpty
                  ? "line.3.horizontal.decrease.circle"
                  : "line.3.horizontal.decrease.circle.fill")
        }
        .accessibilityLabel(Tr("筛选服务类目"))
    }

    private var categoryTitle: String {
        if !category.isEmpty { return Tr(MiniAppCapabilityCategory.all.first { $0.id == category }?.title ?? "全部") }
        if !search.isEmpty { return Tr("搜索结果") }
        return Tr("全部服务")
    }

    private func appRow(_ item: MiniApp) -> some View {
        Button {
            runApp(item)
        } label: {
            HStack(spacing: 12) {
                appIcon(item)

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name)
                        .font(pfStyled(size: 17))
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    if let desc = item.desc, !desc.isEmpty {
                        Text(desc)
                            .font(pfStyled(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }

                    Text(categoryTitle(for: item))
                        .font(pfStyled(size: 11))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                if favoriteIds.contains(item.id) {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                        .accessibilityLabel(Tr("已收藏"))
                }

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                toggleFavorite(item)
            } label: {
                Label(favoriteIds.contains(item.id) ? Tr("取消收藏") : Tr("收藏"),
                      systemImage: favoriteIds.contains(item.id) ? "star.slash" : "star")
            }
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button {
                toggleFavorite(item)
            } label: {
                Label(favoriteIds.contains(item.id) ? Tr("取消收藏") : Tr("收藏"),
                      systemImage: favoriteIds.contains(item.id) ? "star.slash" : "star")
            }
            .tint(C.green)
        }
    }

    private func appIcon(_ item: MiniApp) -> some View {
        MiniAppArtwork(app: item, preferIcon: true, emojiSize: 22)
        .frame(width: 44, height: 44)
        .background(Color(uiColor: .tertiarySystemFill))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var emptyServiceRow: some View {
        VStack(spacing: 8) {
            Image(systemName: "square.stack.3d.up")
                .font(.title2)
                .foregroundStyle(.secondary)
            Text(Tr("这个能力已经预留，具体服务还没有接入"))
                .font(pfStyled(size: 17))
            Text(Tr("后台添加小程序入口后会自动出现在这里，不用重新出包"))
                .font(pfStyled(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
    }

    private func runApp(_ it: MiniApp) {
        MiniAppRecentStore.record(it)
        recentItems = MiniAppRecentStore.items
        MiniAppFeature.open(it)
    }

    private func toggleFavorite(_ it: MiniApp) {
        if let index = favoriteItems.firstIndex(where: { $0.id == it.id }) {
            favoriteItems.remove(at: index)
            favoriteIds.remove(it.id)
        } else {
            favoriteItems.insert(it, at: 0)
            favoriteIds.insert(it.id)
        }
        persistFavorites()
    }

    private func persistFavorites() {
        let snapshotIds = favoriteItems.map(\.id)
        let snapshotSet = Set(snapshotIds)
        let orderedIds = snapshotIds
            + favoriteIds.subtracting(snapshotSet).sorted()
        UserDefaults.standard.set(
            Array(orderedIds.prefix(50)),
            forKey: favKey
        )
        if let data = try? JSONEncoder().encode(favoriteItems) {
            UserDefaults.standard.set(data, forKey: favItemsKey)
        }
    }

    private func loadPinned() {
        let ids = UserDefaults.standard.stringArray(forKey: favKey) ?? []
        favoriteIds = Set(ids)
        if let data = UserDefaults.standard.data(forKey: favItemsKey),
           let cached = try? JSONDecoder().decode([MiniApp].self, from: data) {
            let allowed = Set(ids)
            favoriteItems = cached.filter { allowed.contains($0.id) }
        } else {
            favoriteItems = []
        }
        recentItems = MiniAppRecentStore.items
    }

    private func reloadCatalog() async {
        requestGeneration += 1
        let generation = requestGeneration
        if items.isEmpty { loading = true }
        loadingMore = false
        let page = await API.shared.miniAppsPage(
            kind: "",
            category: category,
            query: search,
            page: 1,
            pageSize: pageSize
        )
        guard generation == requestGeneration else { return }
        items = page.items
        totalCount = page.total
        categoryCounts = page.categoryCounts
            ?? Dictionary(grouping: page.items, by: miniAppCategoryId)
                .mapValues { $0.count }
        hasMore = page.hasMore
        nextPage = 2
        loading = false
        hydrateFavoriteSnapshots(from: page.items)
    }

    private func loadMoreIfNeeded(_ visible: MiniApp) {
        guard visible.id == items.last?.id,
              hasMore,
              !loadingMore,
              !loading else { return }
        loadingMore = true
        let generation = requestGeneration
        let page = nextPage
        Task { await loadNextPage(page, generation: generation) }
    }

    private func loadNextPage(_ page: Int, generation: Int) async {
        let next = await API.shared.miniAppsPage(
            kind: "",
            category: category,
            query: search,
            page: page,
            pageSize: pageSize
        )
        guard generation == requestGeneration else { return }
        let existing = Set(items.map(\.id))
        items.append(contentsOf: next.items.filter {
            !existing.contains($0.id)
        })
        totalCount = next.total
        hasMore = next.hasMore
        nextPage = page + 1
        loadingMore = false
        hydrateFavoriteSnapshots(from: next.items)
    }

    private func hydrateFavoriteSnapshots(from rows: [MiniApp]) {
        guard !favoriteIds.isEmpty else { return }
        var changed = false
        let byId = Dictionary(
            rows.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        for row in rows where favoriteIds.contains(row.id) {
            if let index = favoriteItems.firstIndex(where: { $0.id == row.id }) {
                if favoriteItems[index] != row {
                    favoriteItems[index] = row
                    changed = true
                }
            } else if let fresh = byId[row.id] {
                favoriteItems.append(fresh)
                changed = true
            }
        }
        if changed { persistFavorites() }
    }

    private func categoryTitle(for app: MiniApp) -> String {
        MiniAppCapabilityCategory.all.first {
            $0.id == miniAppCategoryId(for: app)
        }?.title ?? "工具效率"
    }
}

private func miniAppCategoryId(for app: MiniApp) -> String {
    if let category = app.category, !category.isEmpty { return category }
    let raw = (app.name + " " + (app.group ?? "") + " " + (app.desc ?? "")).lowercased()
    for category in MiniAppCapabilityCategory.all {
        if raw.contains(category.title.lowercased()) { return category.id }
        for example in category.examples where raw.contains(example.lowercased()) {
            return category.id
        }
    }
    if app.isGame { return "games" }
    return "tools"
}

private struct MiniAppCategoryListView: View {
    @Environment(\.dismiss) private var dismiss
    let counts: [String: Int]
    let total: Int
    @Binding var selection: String

    var body: some View {
        List {
            Section {
                categoryRow(
                    title: Tr("全部服务"),
                    subtitle: Tr("显示所有已接入的小程序与游戏"),
                    symbol: "square.grid.2x2",
                    tint: .blue,
                    count: total,
                    id: ""
                )
            }

            Section {
                ForEach(MiniAppCapabilityCategory.all) { category in
                    categoryRow(
                        title: Tr(category.title),
                        subtitle: Tr(category.subtitle),
                        symbol: category.symbol,
                        tint: category.tint,
                        count: counts[category.id] ?? 0,
                        id: category.id
                    )
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("服务类目"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func categoryRow(title: String,
                             subtitle: String,
                             symbol: String,
                             tint: Color,
                             count: Int,
                             id: String) -> some View {
        Button {
            selection = id
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 32, height: 32)
                    .background(tint.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(pfStyled(size: 17))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(pfStyled(size: 12))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 8)

                if count > 0 {
                    Text("\(count)")
                        .font(pfStyled(size: 12))
                        .foregroundStyle(.secondary)
                }

                if selection == id {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundColor(.accentColor)
                }
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

public struct MiniAppRuntimeView: View {
    let app: MiniApp
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme

    @State private var title = ""
    @State private var localIndex: URL?
    @State private var localDir: URL?
    @State private var remoteURL: URL?
    @State private var preparedPackage: MiniAppPreparedPackage?
    @State private var loading = true
    @State private var preparingProgress = 0.0
    @State private var errorText = ""
    @State private var offlineFallback = false
    @State private var launchStartedAt = Date()
    @State private var didRecordLaunch = false

    @StateObject private var box = WebBox()

    @State private var capsuleMenu = false

    public init(app: MiniApp) {
        self.app = app
    }

    private var nativePackage: MiniAppPreparedPackage? {
        guard preparedPackage?.info.runtime == "native" else { return nil }
        return preparedPackage
    }

    public var body: some View {

        ZStack(alignment: .topTrailing) {
            if let nativePackage {
                MiniNativeRuntimeView(
                    app: app,
                    package: nativePackage,
                    onTitle: { title = $0 },
                    onExit: { dismiss() },
                    onReady: {
                        recordLaunch(
                            runtime: "native",
                            cacheHit: nativePackage.cacheHit,
                            offline: nativePackage.offlineFallback,
                            bytes: nativePackage.info.bytes
                        )
                    }
                )
            } else if let localIndex {
                MiniAppWebView(index: localIndex,
                               remoteURL: nil,
                               dir: localDir,
                               package: preparedPackage,
                               gameID: app.id,
                               injectBridge: !app.isGame,
                               rankJs: chrisRankJs(game: app.id),
                               box: box,
                               onMessage: handle,
                               onReady: {
                                   recordLaunch(
                                       runtime: "web",
                                       cacheHit: preparedPackage?.cacheHit ?? false,
                                       offline: preparedPackage?.offlineFallback ?? false,
                                       bytes: preparedPackage?.info.bytes ?? 0
                                   )
                               },
                               onScore: { g, s in Task { await API.shared.gameScore(g, s) } },
                               onRank: { g, done in Task { done(await API.shared.gameRankJSONWithAvatars(g)) } },
                               onCloud: { g, done in Task { done(await API.shared.gameRankJSONWithAvatars(g)) } })
            } else if let remoteURL {
                MiniAppWebView(index: nil,
                               remoteURL: remoteURL,
                               dir: nil,
                               package: nil,
                               gameID: app.id,
                               injectBridge: !app.isGame,
                               rankJs: chrisRankJs(game: app.id),
                               box: box,
                               onMessage: handle,
                               onReady: {
                                   recordLaunch(
                                       runtime: "web-remote",
                                       cacheHit: false,
                                       offline: false,
                                       bytes: 0
                                   )
                               },
                               onScore: { g, s in Task { await API.shared.gameScore(g, s) } },
                               onRank: { g, done in Task { done(await API.shared.gameRankJSONWithAvatars(g)) } },
                               onCloud: { g, done in Task { done(await API.shared.gameRankJSONWithAvatars(g)) } })
            } else if loading {
                VStack(spacing: 10) {
                    ProgressView(value: max(0.03, preparingProgress))
                        .progressViewStyle(.linear)
                        .tint(.white)
                        .frame(width: 140)
                    Text("\(Tr("正在准备")) \(Int(max(0.03, preparingProgress) * 100))%")
                        .font(pf(13.5))
                        .foregroundColor(.white.opacity(0.7))
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                VStack(spacing: 12) {
                    Text(errorText.isEmpty ? Tr("打不开") : errorText)
                        .font(pf(14)).foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center).padding(.horizontal, 30)
                    Button { Task { await prepare(force: true) } } label: {
                        Text(Tr("重试")).font(pf(15, .medium)).foregroundColor(.white)
                            .padding(.horizontal, 22).frame(height: 40)
                            .background(Capsule().fill(C.green))
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            if (localIndex != nil || remoteURL != nil), !box.loadError.isEmpty {
                VStack(spacing: 12) {
                    Text(box.loadError)
                        .font(pf(14))
                        .foregroundColor(.white.opacity(0.86))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                    HStack(spacing: 10) {
                        Button(Tr("重新加载")) { box.reload() }
                            .font(pf(15, .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, 18)
                            .frame(height: 40)
                            .background(Capsule().fill(C.green))
                        Button(Tr("检查更新")) {
                            Task { await prepare(force: true) }
                        }
                        .font(pf(14, .medium))
                        .foregroundColor(.white.opacity(0.86))
                        .padding(.horizontal, 16)
                        .frame(height: 40)
                        .background(Capsule().fill(Color.white.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                }
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.black.opacity(0.72))
                )
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.opacity)
            }

            GameWindowCapsule(
                onMenu: { capsuleMenu = true },
                onClose: { dismiss() }
            )
            .padding(.top, 8)
            .padding(.trailing, 10)

            if app.isGame && (localIndex != nil || remoteURL != nil) {
                VStack {
                    Spacer(minLength: 0)
                    HStack {
                        Spacer(minLength: 0)
                        Button {
                            box.web?.evaluateJavaScript("window.chrisRank && chrisRank.show()")
                        } label: {
                            Text("🏆")
                                .font(pfStyled(size: 20))
                                .frame(width: 42, height: 42)
                                .background(Circle().fill(Color.black.opacity(0.35)))
                                .overlay(Circle().stroke(Color.white.opacity(0.18), lineWidth: 0.5))
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 12)
                        .padding(.bottom, 18)
                    }
                }
            }
        }
        .background(Color(hex: 0x0B0E17).ignoresSafeArea())
        .statusBarHidden(false)
        .task {
            launchStartedAt = Date()
            await prepare()
        }
        .onAppear {
            Task { @MainActor in
                if app.isGame {
                    GameRuntimeWarmup.warm()
                } else {
                    MiniAppRuntimeWarmup.warm()
                }
            }
            updateStatusBarStyle()
        }
        .onDisappear {
            box.shutdown()
            Task { @MainActor in
                MiniAppRuntimeWarmup.cool()
            }
            MiniAppFeature.setLightStatusBar(false)
        }
        .onChange(of: scenePhase) { phase in
            box.lifecycle(show: phase == .active)
        }
        .onChange(of: preparedPackage?.info.runtime) { _ in
            updateStatusBarStyle()
        }
        .onChange(of: colorScheme) { _ in
            updateStatusBarStyle()
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: UIApplication.didReceiveMemoryWarningNotification
            )
        ) { _ in
            box.purgeMemory()
        }
        .confirmationDialog(title.isEmpty ? app.name : title, isPresented: $capsuleMenu, titleVisibility: .visible) {
            if app.isGame {
                Button(Tr("好友排名")) {
                    box.web?.evaluateJavaScript(
                        "window.chrisRank && chrisRank.show()"
                    )
                }
            }
            if remoteURL != nil {
                Button(Tr("重新加载")) { box.reload() }
            } else {
                Button(Tr("检查更新")) { Task { await prepare(force: true) } }
            }
            Button(Tr("关闭"), role: .destructive) { dismiss() }
            Button(Tr("取消"), role: .cancel) { }
        }
    }

    private var directRemoteURL: URL? {
        let raw = app.url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: raw),
              url.scheme?.lowercased() == "https" else {
            return nil
        }
        let path = url.path.lowercased()
        if path.contains("/miniapps/") || path.contains("/games/") {
            return nil
        }
        return url
    }

    private func prepare(force: Bool = false) async {
        loading = true
        errorText = ""
        preparingProgress = 0.03
        offlineFallback = false
        if let directRemoteURL {
            localIndex = nil
            localDir = nil
            preparedPackage = nil
            remoteURL = directRemoteURL
            loading = false
            return
        }
        remoteURL = nil
        do {
            let package = try await MiniAppPackageStore.shared.prepare(
                app: app,
                force: force
            ) { value in
                Task { @MainActor in
                    self.setPreparingProgress(value)
                }
            }
            preparedPackage = package
            offlineFallback = package.offlineFallback
            if package.info.runtime == "native" {
                localIndex = nil
                localDir = package.rootURL
            } else {
                localDir = package.rootURL
                localIndex = package.entryURL
            }
        } catch {
            errorText = Tr("下载失败：") + error.localizedDescription
        }
        loading = false
    }

    private func setPreparingProgress(_ value: Double) {
        preparingProgress = max(preparingProgress, value)
    }

    private func handle(_ dict: [String: Any]) {
        let fn = (dict["fn"] as? String) ?? ""
        switch fn {
        case "title":
            title = (dict["title"] as? String) ?? ""
        case "toast":
            MiniAppFeature.showToast((dict["title"] as? String) ?? "")
        case "loading":
            break
        case "vibrate":
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case "clipboard":
            UIPasteboard.general.string = (dict["text"] as? String) ?? ""
            MiniAppFeature.showToast(Tr("已复制"))
        case "share":
            MiniAppFeature.showToast(Tr("已分享"))
        case "exit":
            dismiss()
        default:
            break
        }
    }

    private func updateStatusBarStyle() {
        let lightContent = nativePackage != nil
            ? colorScheme == .dark
            : true
        MiniAppFeature.setLightStatusBar(lightContent)
    }

    private func recordLaunch(runtime: String,
                              cacheHit: Bool,
                              offline: Bool,
                              bytes: Int) {
        guard !didRecordLaunch else { return }
        didRecordLaunch = true
        let elapsed = Int(
            max(0, Date().timeIntervalSince(launchStartedAt) * 1000)
        )
        let version = preparedPackage?.info.version
            ?? app.version
            ?? "remote"
        MiniAppRuntimeMetrics.record(
            MiniAppLaunchRecord(
                appID: app.id,
                version: version,
                runtime: runtime,
                startedAt: launchStartedAt,
                firstFrameMS: elapsed,
                cacheHit: cacheHit,
                offlineFallback: offline,
                bytes: bytes,
                retries: box.retryCount,
                degraded: offline || box.retryCount > 0
            )
        )
    }
}

struct MiniAppWebView: UIViewRepresentable {
    let index: URL?
    let remoteURL: URL?
    let dir: URL?
    let package: MiniAppPreparedPackage?
    let gameID: String
    let injectBridge: Bool

    let rankJs: String
    let box: WebBox
    let onMessage: ([String: Any]) -> Void
    let onReady: () -> Void

    var onScore: ((String, Int) -> Void)? = nil
    var onRank: ((String, @escaping (String) -> Void) -> Void)? = nil
    var onCloud: ((String, @escaping (String) -> Void) -> Void)? = nil

    func makeUIView(context: Context) -> WKWebView {
        let cfg = GameRuntimeConfiguration.make()
        if injectBridge {
            cfg.websiteDataStore = .nonPersistent()
        }
        if !rankJs.isEmpty {
            cfg.userContentController.addUserScript(
                WKUserScript(source: rankJs, injectionTime: .atDocumentStart, forMainFrameOnly: true))

            context.coordinator.rank.onScore = onScore
            context.coordinator.rank.onRank = onRank
            context.coordinator.rank.onCloud = onCloud
            context.coordinator.rank.gameID = gameID
            cfg.userContentController.add(context.coordinator.rank, name: "chrisRank")
        }
        if injectBridge {
            cfg.userContentController.add(context.coordinator, name: "wx")
            cfg.userContentController.add(context.coordinator, name: "wxRequest")
            cfg.userContentController.add(context.coordinator, name: "wxRuntime")
            let safe = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first?.keyWindow?.safeAreaInsets
                ?? UIEdgeInsets.zero
            let storage = MiniAppStorage.load(gameID)
            let storageJSON = (try? JSONSerialization.data(
                withJSONObject: storage
            )).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
            let js = miniAppWxBridge(base: API.shared.base)
                .replacingOccurrences(
                    of: "__XINGYAN_APP_ID__",
                    with: Self.jsLiteral(gameID)
                )
                .replacingOccurrences(
                    of: "__XINGYAN_STORAGE_SEED__",
                    with: storageJSON
                )
                .replacingOccurrences(
                    of: "__XINGYAN_SAFE_TOP__",
                    with: String(Int(max(0, safe.top)))
                )
                .replacingOccurrences(
                    of: "__XINGYAN_SAFE_BOTTOM__",
                    with: String(Int(max(0, safe.bottom)))
                )
            cfg.userContentController.addUserScript(
                WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        let v = WKWebView(frame: .zero, configuration: cfg)
        GameRuntimeConfiguration.configure(v)
        v.navigationDelegate = context.coordinator
        v.uiDelegate = context.coordinator
        context.coordinator.localRoot = dir
        context.coordinator.remoteURL = remoteURL
        context.coordinator.remoteHost = remoteURL?.host?.lowercased()
        context.coordinator.package = package
        context.coordinator.appID = gameID
        context.coordinator.box = box
        context.coordinator.onReady = onReady
        context.coordinator.web = v
        context.coordinator.controller = cfg.userContentController
        context.coordinator.rank.web = v
        box.web = v
        box.loadError = ""
        box.progress = 0.12
        context.coordinator.progressObservation = v.observe(
            \.estimatedProgress,
            options: [.new]
        ) { [weak coordinator = context.coordinator] web, _ in
            let progress = max(0.12, web.estimatedProgress)
            DispatchQueue.main.async {
                coordinator?.box?.progress = progress
            }
        }
        if let index {
            v.loadFileURL(
                index,
                allowingReadAccessTo: dir ?? index.deletingLastPathComponent()
            )
        } else if let remoteURL {
            v.load(URLRequest(url: remoteURL))
        }
        return v
    }

    func updateUIView(_ v: WKWebView, context: Context) {
        context.coordinator.onReady = onReady
        context.coordinator.onMessage = onMessage
    }

    static func dismantleUIView(_ webView: WKWebView,
                                coordinator: Coord) {
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
        coordinator.shutdown()
        webView.removeFromSuperview()
    }

    func makeCoordinator() -> Coord { Coord(onMessage: onMessage) }

    private static func jsLiteral(_ value: String) -> String {
        guard let data = try? JSONSerialization.data(
            withJSONObject: [value]
        ), let array = String(data: data, encoding: .utf8) else {
            return "\"\""
        }
        return String(array.dropFirst().dropLast())
    }

    final class Coord: NSObject,
                        WKScriptMessageHandler,
                        WKNavigationDelegate,
                        WKUIDelegate {
        var onMessage: ([String: Any]) -> Void
        var onReady: (() -> Void)?

        let rank = RankBridge()
        weak var web: WKWebView?
        weak var controller: WKUserContentController?
        weak var box: WebBox?
        var appID = ""
        var localRoot: URL?
        var remoteURL: URL?
        var remoteHost: String?
        var package: MiniAppPreparedPackage?
        private var didReportReady = false
        private var terminationRecoveries = 0
        var progressObservation: NSKeyValueObservation?
        private static let requestSession: URLSession = {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.httpShouldSetCookies = false
            configuration.httpCookieAcceptPolicy = .never
            configuration.urlCache = nil
            return URLSession(
                configuration: configuration,
                delegate: DirectOnlySessionDelegate(),
                delegateQueue: nil
            )
        }()
        init(onMessage: @escaping ([String: Any]) -> Void) { self.onMessage = onMessage }

        func shutdown() {
            progressObservation?.invalidate()
            progressObservation = nil
            controller?.removeAllScriptMessageHandlers()
            controller?.removeAllUserScripts()
            controller = nil
            web?.navigationDelegate = nil
            web?.uiDelegate = nil
            web = nil
            if Thread.isMainThread {
                UIApplication.shared.isIdleTimerDisabled = false
            }
        }

        func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "wxRuntime" {
                handleRuntime(message.body)
                return
            }
            if message.name == "wxRequest" {
                handleRequest(message.body)
                return
            }
            if let d = message.body as? [String: Any] { onMessage(d) }
            else if let s = message.body as? String { onMessage(["fn": s]) }
        }

        private func handleRuntime(_ body: Any) {
            guard let request = body as? [String: Any],
                  let id = request["id"] as? String,
                  let action = request["action"] as? String else {
                return
            }
            let payload = request["payload"] as? [String: Any] ?? [:]
            switch action {
            case "loadSubpackage":
                guard let name = payload["name"] as? String,
                      let package else {
                    finishRuntime(id: id, payload: [
                        "ok": false,
                        "errMsg": "loadSubpackage:fail"
                    ])
                    return
                }
                Task { [weak self] in
                    do {
                        let root = try await MiniAppPackageStore.shared
                            .prepareSubpackage(name, package: package)
                        await MainActor.run {
                            self?.finishRuntime(id: id, payload: [
                                "ok": true,
                                "root": root.absoluteString
                            ])
                        }
                    } catch {
                        await MainActor.run {
                            self?.finishRuntime(id: id, payload: [
                                "ok": false,
                                "errMsg": error.localizedDescription
                            ])
                        }
                    }
                }
            case "setClipboardData":
                let text = payload["data"] as? String ?? ""
                UIPasteboard.general.string = text
                MiniAppFeature.showToast(Tr("已复制"))
                finishRuntime(id: id, payload: ["ok": true])
            case "getClipboardData":
                finishRuntime(id: id, payload: [
                    "ok": true,
                    "data": UIPasteboard.general.string ?? ""
                ])
            case "makePhoneCall":
                let raw = payload["phoneNumber"] as? String ?? ""
                let clean = raw.filter { $0.isNumber || $0 == "+" }
                guard !clean.isEmpty,
                      let url = URL(string: "tel://" + clean) else {
                    finishRuntime(id: id, payload: [
                        "ok": false,
                        "errMsg": "makePhoneCall:fail"
                    ])
                    return
                }
                UIApplication.shared.open(url, options: [:]) { [weak self] done in
                    DispatchQueue.main.async {
                        self?.finishRuntime(
                            id: id,
                            payload: ["ok": done]
                        )
                    }
                }
            case "showModal":
                presentModal(id: id, payload: payload)
            case "share":
                presentShare(id: id, payload: payload)
            case "vibrateLong":
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                finishRuntime(id: id, payload: ["ok": true])
            case "setKeepScreenOn":
                let on = (payload["keepScreenOn"] as? Bool) ?? false
                UIApplication.shared.isIdleTimerDisabled = on
                finishRuntime(id: id, payload: ["ok": true])
            case "storageSet":
                let key = payload["key"] as? String ?? ""
                let value = payload["value"] as? String ?? ""
                let ok = !key.isEmpty && MiniAppStorage.set(
                    appID,
                    key: key,
                    json: value
                )
                finishRuntime(id: id, payload: [
                    "ok": ok,
                    "errMsg": ok
                        ? "setStorage:ok"
                        : "setStorage:fail"
                ])
            case "storageRemove":
                let key = payload["key"] as? String ?? ""
                if !key.isEmpty {
                    _ = MiniAppStorage.remove(appID, key: key)
                }
                finishRuntime(id: id, payload: ["ok": true])
            case "storageClear":
                MiniAppStorage.clear(appID)
                finishRuntime(id: id, payload: ["ok": true])
            default:
                finishRuntime(id: id, payload: [
                    "ok": false,
                    "errMsg": "\(action):fail"
                ])
            }
        }

        private func presentModal(id: String, payload: [String: Any]) {
            guard let top = topViewController() else {
                finishRuntime(id: id, payload: [
                    "ok": false,
                    "errMsg": "showModal:fail"
                ])
                return
            }
            let alert = UIAlertController(
                title: payload["title"] as? String ?? "",
                message: payload["content"] as? String ?? "",
                preferredStyle: .alert
            )
            let showCancel = (payload["showCancel"] as? Bool) ?? true
            if showCancel {
                alert.addAction(UIAlertAction(
                    title: payload["cancelText"] as? String ?? Tr("取消"),
                    style: .cancel
                ) { [weak self] _ in
                    self?.finishRuntime(id: id, payload: [
                        "ok": true,
                        "confirm": false,
                        "cancel": true
                    ])
                })
            }
            alert.addAction(UIAlertAction(
                title: payload["confirmText"] as? String ?? Tr("确定"),
                style: .default
            ) { [weak self] _ in
                self?.finishRuntime(id: id, payload: [
                    "ok": true,
                    "confirm": true,
                    "cancel": false
                ])
            })
            top.present(alert, animated: true)
        }

        private func presentShare(id: String, payload: [String: Any]) {
            let title = payload["title"] as? String ?? ""
            let path = payload["path"] as? String ?? ""
            let remoteBase = package?.remoteDir
            let url: URL?
            if path.hasPrefix("http://") || path.hasPrefix("https://") {
                url = URL(string: path)
            } else if !path.isEmpty, let remoteBase {
                url = URL(string: path, relativeTo: remoteBase)?.absoluteURL
            } else {
                url = remoteBase ?? remoteURL ?? API.shared.assetURL(
                    package?.info.entry ?? ""
                )
            }
            guard let top = topViewController() else {
                finishRuntime(id: id, payload: [
                    "ok": false,
                    "errMsg": "share:fail"
                ])
                return
            }
            var items: [Any] = []
            if !title.isEmpty { items.append(title) }
            if let url { items.append(url) }
            guard !items.isEmpty else {
                finishRuntime(id: id, payload: [
                    "ok": false,
                    "errMsg": "share:fail"
                ])
                return
            }
            let activity = UIActivityViewController(
                activityItems: items,
                applicationActivities: nil
            )
            if let popover = activity.popoverPresentationController {
                popover.sourceView = top.view
                popover.sourceRect = CGRect(
                    x: top.view.bounds.midX,
                    y: top.view.bounds.maxY - 1,
                    width: 1,
                    height: 1
                )
            }
            top.present(activity, animated: true)
            finishRuntime(id: id, payload: ["ok": true])
        }

        private func topViewController() -> UIViewController? {
            var top = web?.window?.rootViewController
            while let presented = top?.presentedViewController {
                top = presented
            }
            return top
        }

        private func finishRuntime(id: String, payload: [String: Any]) {
            guard let data = try? JSONSerialization.data(
                withJSONObject: payload
            ), let json = String(data: data, encoding: .utf8),
                let idData = try? JSONSerialization.data(
                    withJSONObject: [id]
                ), let idArray = String(data: idData, encoding: .utf8) else {
                return
            }
            let literal = String(idArray.dropFirst().dropLast())
            let script =
                "window.__xingyanRuntimeResolve && window.__xingyanRuntimeResolve(\(literal), \(json));"
            if Thread.isMainThread {
                web?.evaluateJavaScript(script)
            } else {
                DispatchQueue.main.async { [weak self] in
                    self?.web?.evaluateJavaScript(script)
                }
            }
        }

        private func handleRequest(_ body: Any) {
            guard let request = body as? [String: Any],
                  let id = request["id"] as? String,
                  !id.isEmpty,
                  let rawURL = request["url"] as? String,
                  let url = allowedAPIURL(rawURL) else {
                failRequest(body, message: "只允许访问星言 API")
                return
            }
            let method = ((request["method"] as? String) ?? "GET").uppercased()
            guard ["GET", "POST", "PUT", "PATCH", "DELETE"].contains(method) else {
                failRequest(id: id, message: "不支持的请求方法")
                return
            }

            var native = URLRequest(url: url)
            native.httpMethod = method
            native.timeoutInterval = 20
            if let headers = request["header"] as? [String: Any] {
                for (key, value) in headers {
                    let lower = key.lowercased()
                    if ["authorization", "cookie", "host", "content-length"]
                        .contains(lower) {
                        continue
                    }
                    native.setValue(String(describing: value),
                                    forHTTPHeaderField: key)
                }
            }
            if method != "GET", let payload = request["data"],
               !(payload is NSNull) {
                if JSONSerialization.isValidJSONObject(payload) {
                    native.httpBody = try? JSONSerialization.data(
                        withJSONObject: payload
                    )
                } else if let text = payload as? String {
                    native.httpBody = Data(text.utf8)
                }
                if native.value(forHTTPHeaderField: "Content-Type") == nil {
                    native.setValue("application/json",
                                    forHTTPHeaderField: "Content-Type")
                }
            }
            let token = API.shared.token
            if !token.isEmpty {
                native.setValue("Bearer " + token,
                                forHTTPHeaderField: "Authorization")
            }

            Task { [weak self] in
                do {
                    let (data, response) = try await Self.requestSession.data(
                        for: native
                    )
                    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                    let value: Any
                    if let object = try? JSONSerialization.jsonObject(
                        with: data
                    ) {
                        value = object
                    } else {
                        value = String(data: data, encoding: .utf8) ?? ""
                    }
                    await MainActor.run {
                        self?.finishRequest(
                            id: id,
                            payload: [
                                "ok": true,
                                "statusCode": status,
                                "data": value
                            ]
                        )
                    }
                } catch {
                    await MainActor.run {
                        self?.finishRequest(
                            id: id,
                            payload: [
                                "ok": false,
                                "errMsg": error.localizedDescription
                            ]
                        )
                    }
                }
            }
        }

        private func failRequest(_ body: Any, message: String) {
            guard let request = body as? [String: Any],
                  let id = request["id"] as? String else { return }
            failRequest(id: id, message: message)
        }

        private func failRequest(id: String, message: String) {
            finishRequest(id: id, payload: ["ok": false, "errMsg": message])
        }

        private func finishRequest(id: String, payload: [String: Any]) {
            guard let data = try? JSONSerialization.data(withJSONObject: payload),
                  let text = String(data: data, encoding: .utf8),
                  let idData = try? JSONEncoder().encode(id),
                  let idLiteral = String(data: idData, encoding: .utf8),
                  let payloadData = try? JSONEncoder().encode(text),
                  let payloadLiteral = String(
                    data: payloadData,
                    encoding: .utf8
                  ) else { return }
            web?.evaluateJavaScript(
                "window.__chrisRequestResolve(\(idLiteral),\(payloadLiteral));"
            )
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.cancel)
                return
            }
            if navigationAction.targetFrame?.isMainFrame == false {
                decisionHandler(.allow)
                return
            }
            if allowedNavigation(url) {
                decisionHandler(.allow)
            } else {
                let scheme = url.scheme?.lowercased() ?? ""
                if scheme == "tel" || scheme == "mailto" {
                    UIApplication.shared.open(url)
                } else if navigationAction.navigationType == .linkActivated {
                    MiniAppFeature.showToast(Tr("仅支持小程序内部页面"))
                }
                decisionHandler(.cancel)
            }
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            if let url = navigationAction.request.url, allowedNavigation(url) {
                webView.load(navigationAction.request)
            } else if let url = navigationAction.request.url,
                      ["tel", "mailto"].contains(url.scheme?.lowercased() ?? "") {
                UIApplication.shared.open(url)
            }
            return nil
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            box?.markLoaded()
            if !didReportReady {
                didReportReady = true
                onReady?()
            }
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation!,
            withError error: Error
        ) {
            let ns = error as NSError
            if ns.domain == NSURLErrorDomain
                && ns.code == NSURLErrorCancelled {
                return
            }
            box?.report(error)
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation!,
            withError error: Error
        ) {
            let ns = error as NSError
            if ns.domain == NSURLErrorDomain
                && ns.code == NSURLErrorCancelled {
                return
            }
            box?.report(error)
        }

        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            if terminationRecoveries < 2 {
                terminationRecoveries += 1
                box?.reportProcessTerminated()
                webView.reload()
            } else {
                box?.loadError = Tr("小程序页面进程异常退出，请重新进入")
            }
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptAlertPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping () -> Void
        ) {
            guard let top = topViewController() else {
                completionHandler()
                return
            }
            let alert = UIAlertController(title: nil,
                                          message: message,
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(
                title: Tr("好"),
                style: .default
            ) { _ in completionHandler() })
            top.present(alert, animated: true)
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptConfirmPanelWithMessage message: String,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (Bool) -> Void
        ) {
            guard let top = topViewController() else {
                completionHandler(false)
                return
            }
            let alert = UIAlertController(title: nil,
                                          message: message,
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(
                title: Tr("取消"),
                style: .cancel
            ) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(
                title: Tr("确定"),
                style: .default
            ) { _ in completionHandler(true) })
            top.present(alert, animated: true)
        }

        func webView(
            _ webView: WKWebView,
            runJavaScriptTextInputPanelWithPrompt prompt: String,
            defaultText: String?,
            initiatedByFrame frame: WKFrameInfo,
            completionHandler: @escaping (String?) -> Void
        ) {
            guard let top = topViewController() else {
                completionHandler(nil)
                return
            }
            let alert = UIAlertController(title: prompt,
                                          message: nil,
                                          preferredStyle: .alert)
            alert.addTextField { field in
                field.text = defaultText
            }
            alert.addAction(UIAlertAction(
                title: Tr("取消"),
                style: .cancel
            ) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(
                title: Tr("确定"),
                style: .default
            ) { _ in completionHandler(alert.textFields?.first?.text) })
            top.present(alert, animated: true)
        }

        private func allowedNavigation(_ url: URL) -> Bool {
            let scheme = url.scheme?.lowercased() ?? ""
            if scheme == "about" || scheme == "data" || scheme == "blob" {
                return true
            }
            if scheme == "file" {
                guard let root = localRoot?.standardizedFileURL.path else {
                    return false
                }
                let path = url.standardizedFileURL.path
                return path == root || path.hasPrefix(root + "/")
            }
            if scheme == "https" || scheme == "http" {
                let host = url.host?.lowercased() ?? ""
                if let remoteHost, !remoteHost.isEmpty, host == remoteHost {
                    return true
                }
                if let base = URL(string: API.shared.base),
                   host == base.host?.lowercased(),
                   scheme == base.scheme?.lowercased() {
                    return true
                }
            }
            return false
        }

        private func allowedAPIURL(_ raw: String) -> URL? {
            let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty, !value.hasPrefix("//"),
                  let base = URL(string: API.shared.base),
                  let target = URL(string: value, relativeTo: base)?.absoluteURL,
                  target.user == nil, target.password == nil,
                  target.scheme?.lowercased() == base.scheme?.lowercased(),
                  target.host?.lowercased() == base.host?.lowercased(),
                  effectivePort(target) == effectivePort(base) else {
                return nil
            }
            return target
        }

        private func effectivePort(_ url: URL) -> Int {
            if let port = url.port { return port }
            switch url.scheme?.lowercased() {
            case "https": return 443
            case "http": return 80
            default: return -1
            }
        }
    }
}

final class DirectOnlySessionDelegate: NSObject,
                                       URLSessionTaskDelegate {
    func urlSession(_ session: URLSession,
                    task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

public func miniAppFileList(baseDir: URL) async -> [String] {
    let fallback = ["index.html", "js/adapter.js", "js/engine.js", "js/sound.js", "js/main.js"]
    guard let data = try? await API.shared.assetData(baseDir.appendingPathComponent("files.json")),
          let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        return fallback
    }
    if let arr = obj["files"] as? [String], !arr.isEmpty {
        return arr
    }
    if let rows = obj["files"] as? [[String: Any]] {
        let paths = rows.compactMap {
            ($0["path"] as? String) ?? ($0["name"] as? String)
        }.filter { !$0.isEmpty }
        if !paths.isEmpty { return paths }
    }
    return fallback
}

func miniAppWxBridge(base: String) -> String {
    let b = base.replacingOccurrences(of: "\"", with: "\\\"")
    return """
    (function () {
      if (window.wx && window.wx.__chris) return;
      var APP_ID = __XINGYAN_APP_ID__;
      var STORAGE = __XINGYAN_STORAGE_SEED__ || {};
      var SAFE_TOP = __XINGYAN_SAFE_TOP__ || 0;
      var SAFE_BOTTOM = __XINGYAN_SAFE_BOTTOM__ || 0;
      var BASE = "\(b)", REQUEST_SEQ = 0, REQUESTS = {}, RUNTIME_SEQ = 0, RUNTIMES = {};
      var APP_SHOW_LISTENERS = [], APP_HIDE_LISTENERS = [];
      function post(o) { try { window.webkit.messageHandlers.wx.postMessage(o); } catch (e) { } }
      function abs(u) { return /^https?:/i.test(u) ? u : (BASE + (u.charAt(0) === '/' ? u : '/' + u)); }
      function local(u) {
        try { return new URL(String(u || ''), window.location.href).href; }
        catch (e) { return String(u || ''); }
      }
      function parse(v, fallback) {
        try { return JSON.parse(v); } catch (e) { return fallback; }
      }
      function runtimeCall(action, payload, options, method) {
        var id = 'x' + (++RUNTIME_SEQ);
        RUNTIMES[id] = { options: options || {}, method: method || action };
        try {
          window.webkit.messageHandlers.wxRuntime.postMessage({
            id: id,
            action: action,
            payload: payload || {}
          });
        } catch (e) {
          delete RUNTIMES[id];
          if (options && options.fail) options.fail({ errMsg: String(e) });
          if (options && options.complete) options.complete({ errMsg: String(e) });
        }
        return id;
      }
      window.__xingyanRuntimeResolve = function (id, result) {
        var item = RUNTIMES[id];
        if (!item) return;
        delete RUNTIMES[id];
        var response = result || {};
        if (!response.errMsg) {
          response.errMsg = item.method + (response.ok === false ? ':fail' : ':ok');
        }
        var o = item.options || {};
        if (response.ok !== false) {
          if (o.success) o.success(response);
        } else if (o.fail) {
          o.fail(response);
        }
        if (o.complete) o.complete(response);
      };
      window.__xingyanAppLifecycle = function (kind) {
        var list = kind === 'hide' ? APP_HIDE_LISTENERS : APP_SHOW_LISTENERS;
        list.forEach(function (cb) { try { cb({}); } catch (e) { } });
      };
      window.__chrisRequestResolve = function (id, text) {
        var item = REQUESTS[id];
        if (!item) return;
        delete REQUESTS[id];
        var response;
        try { response = JSON.parse(text || '{}'); }
        catch (e) { response = { ok: false, errMsg: '响应解析失败' }; }
        if (response.ok) {
          if (item.success) item.success({
            statusCode: Number(response.statusCode) || 0,
            data: response.data
          });
        } else if (item.fail) {
          item.fail({ errMsg: response.errMsg || 'request:fail' });
        }
        if (item.complete) item.complete();
      };
      var api = {
        __chris: true,
        setNavigationBarTitle: function (o) { post({ fn: 'title', title: (o && o.title) || '' }); },
        setNavigationBarColor: function () { },
        showToast: function (o) { post({ fn: 'toast', title: (o && o.title) || '' }); },
        hideToast: function () { },
        showLoading: function (o) { post({ fn: 'toast', title: (o && o.title) || '加载中' }); },
        hideLoading: function () { },
        showModal: function (o) {
          o = o || {};
          runtimeCall('showModal', {
            title: String(o.title || ''),
            content: String(o.content || ''),
            showCancel: o.showCancel !== false,
            confirmText: String(o.confirmText || '确定'),
            cancelText: String(o.cancelText || '取消')
          }, o, 'showModal');
        },
        vibrateShort: function () { post({ fn: 'vibrate' }); },
        vibrateLong: function (o) { runtimeCall('vibrateLong', {}, o, 'vibrateLong'); },
        setStorageSync: function (k, v) {
          var key = String(k || '');
          var raw = JSON.stringify(v);
          if (raw === undefined) raw = 'null';
          var next = Object.assign({}, STORAGE);
          next[key] = raw;
          var size = 0;
          Object.keys(next).forEach(function (name) {
            size += (name.length + String(next[name] || '').length) * 2;
          });
          if (size > 10 * 1024 * 1024) {
            throw new Error('setStorageSync:fail storage limit exceeded');
          }
          STORAGE = next;
          runtimeCall('storageSet', { key: key, value: raw }, null, 'setStorage');
        },
        getStorageSync: function (k) {
          var key = String(k || '');
          if (!Object.prototype.hasOwnProperty.call(STORAGE, key)) return '';
          return parse(STORAGE[key], '');
        },
        removeStorageSync: function (k) {
          var key = String(k || '');
          delete STORAGE[key];
          runtimeCall('storageRemove', { key: key }, null, 'removeStorage');
        },
        clearStorageSync: function () {
          STORAGE = {};
          runtimeCall('storageClear', {}, null, 'clearStorage');
        },
        setStorage: function (o) {
          try { api.setStorageSync(o && o.key, o && o.data); if (o && o.success) o.success({ errMsg: 'setStorage:ok' }); }
          catch (e) { if (o && o.fail) o.fail({ errMsg: String(e) }); }
        },
        getStorage: function (o) {
          try { if (o && o.success) o.success({ data: api.getStorageSync(o && o.key), errMsg: 'getStorage:ok' }); }
          catch (e) { if (o && o.fail) o.fail({ errMsg: String(e) }); }
        },
        removeStorage: function (o) {
          try { api.removeStorageSync(o && o.key); if (o && o.success) o.success({ errMsg: 'removeStorage:ok' }); }
          catch (e) { if (o && o.fail) o.fail({ errMsg: String(e) }); }
        },
        clearStorage: function (o) {
          try { api.clearStorageSync(); if (o && o.success) o.success({ errMsg: 'clearStorage:ok' }); }
          catch (e) { if (o && o.fail) o.fail({ errMsg: String(e) }); }
        },
        getStorageInfoSync: function () {
          var keys = Object.keys(STORAGE), size = 0;
          keys.forEach(function (k) {
            size += (k.length + String(STORAGE[k] || '').length) * 2;
          });
          return {
            keys: keys,
            currentSize: Math.ceil(size / 1024),
            limitSize: 10240
          };
        },
        request: function (o) {
          o = o || {};
          var id = 'r' + (++REQUEST_SEQ);
          REQUESTS[id] = o;
          try {
            window.webkit.messageHandlers.wxRequest.postMessage({
              id: id,
              url: String(o.url || ''),
              method: String(o.method || 'GET'),
              header: o.header || {},
              data: (o.data === undefined ? null : o.data)
            });
          } catch (e) {
            delete REQUESTS[id];
            if (o.fail) o.fail({ errMsg: String(e) });
            if (o.complete) o.complete();
          }
        },
        getSystemInfoSync: function () {
          return { platform: 'ios', brand: 'Apple', model: 'iPhone', system: 'iOS',
                   windowWidth: window.innerWidth, windowHeight: window.innerHeight,
                   pixelRatio: window.devicePixelRatio || 2,
                   statusBarHeight: SAFE_TOP,
                   screenWidth: (window.screen && screen.width) || window.innerWidth,
                   screenHeight: (window.screen && screen.height) || window.innerHeight,
                   safeArea: {
                     top: SAFE_TOP,
                     bottom: Math.max(0, window.innerHeight - SAFE_BOTTOM),
                     left: 0,
                     right: window.innerWidth
                   } };
        },
        getSystemInfo: function (o) {
          setTimeout(function () { if (o && o.success) o.success(api.getSystemInfoSync()); }, 0);
        },
        getWindowInfo: function () {
          return { windowWidth: window.innerWidth, windowHeight: window.innerHeight,
                   screenWidth: window.innerWidth, screenHeight: window.innerHeight,
                   pixelRatio: window.devicePixelRatio || 2 };
        },
        getDeviceInfo: function () {
          return { brand: 'Apple', model: 'iPhone', platform: 'ios', system: 'iOS' };
        },
        getAppBaseInfo: function () {
          return { SDKVersion: '3.0.0', language: 'zh_CN', version: '1.0.0' };
        },
        getNetworkType: function (o) {
          var online = typeof navigator === 'undefined'
            ? true
            : navigator.onLine !== false;
          var type = online ? 'wifi' : 'none';
          setTimeout(function () { if (o && o.success) o.success({ networkType: type }); }, 0);
        },
        onNetworkStatusChange: function (cb) {
          if (typeof cb !== 'function') return;
          api.__networkListeners = api.__networkListeners || [];
          api.__networkListeners.push(cb);
          var online = typeof navigator === 'undefined'
            ? true
            : navigator.onLine !== false;
          cb({ isConnected: online, networkType: online ? 'wifi' : 'none' });
        },
        offNetworkStatusChange: function (cb) {
          api.__networkListeners = (api.__networkListeners || []).filter(function (x) { return x !== cb; });
        },
        canIUse: function (name) { return !!(name && api[name]); },
        nextTick: function (cb) { setTimeout(cb || function () { }, 0); },
        getMenuButtonBoundingClientRect: function () {
          return { top: SAFE_TOP + 6, bottom: SAFE_TOP + 38,
                   left: window.innerWidth - 60, right: window.innerWidth - 10,
                   width: 50, height: 32 };
        },
        pageScrollTo: function (o) {
          window.scrollTo({ top: (o && o.scrollTop) || 0, behavior: 'smooth' });
        },
        setClipboardData: function (o) {
          o = o || {};
          runtimeCall('setClipboardData', {
            data: String(o.data || '')
          }, o, 'setClipboardData');
        },
        getClipboardData: function (o) {
          runtimeCall('getClipboardData', {}, o || {}, 'getClipboardData');
        },
        getAccountInfoSync: function () {
          return { miniProgram: { appId: APP_ID, envVersion: 'release' } };
        },
        reportAnalytics: function () { },
        getLaunchOptionsSync: function () {
          var query = {};
          try {
            new URLSearchParams(window.location.search).forEach(function (v, k) {
              query[k] = v;
            });
          } catch (e) { }
          return { scene: 1001, query: query, path: window.location.pathname };
        },
        getEnterOptionsSync: function () { return api.getLaunchOptionsSync(); },
        showShareMenu: function () { }, hideShareMenu: function () { },
        onShareAppMessage: function () { },
        onShow: function (cb) {
          if (typeof cb === 'function') APP_SHOW_LISTENERS.push(cb);
        },
        onHide: function (cb) {
          if (typeof cb === 'function') APP_HIDE_LISTENERS.push(cb);
        },
        onError: function () { }, onUnhandledRejection: function () { },
        onAppShow: function (cb) {
          if (typeof cb === 'function') APP_SHOW_LISTENERS.push(cb);
        },
        onAppHide: function (cb) {
          if (typeof cb === 'function') APP_HIDE_LISTENERS.push(cb);
        },
        offAppShow: function (cb) {
          APP_SHOW_LISTENERS = APP_SHOW_LISTENERS.filter(function (x) { return x !== cb; });
        },
        offAppHide: function (cb) {
          APP_HIDE_LISTENERS = APP_HIDE_LISTENERS.filter(function (x) { return x !== cb; });
        },
        shareAppMessage: function (o) {
          o = o || {};
          runtimeCall('share', {
            title: String(o.title || ''),
            path: String(o.path || '')
          }, o, 'shareAppMessage');
        },
        loadSubpackage: function (o) {
          o = o || {};
          runtimeCall('loadSubpackage', {
            name: String(o.name || '')
          }, o, 'loadSubpackage');
        },
        makePhoneCall: function (o) {
          o = o || {};
          runtimeCall('makePhoneCall', {
            phoneNumber: String(o.phoneNumber || '')
          }, o, 'makePhoneCall');
        },
        setKeepScreenOn: function (o) {
          o = o || {};
          runtimeCall('setKeepScreenOn', {
            keepScreenOn: !!o.keepScreenOn
          }, o, 'setKeepScreenOn');
        },
        exitMiniProgram: function () { post({ fn: 'exit' }); },
        navigateTo: function (o) {
          if (!o || !o.url) return;
          window.location.href = local(o.url);
          if (o.success) o.success({ errMsg: 'navigateTo:ok' });
        },
        redirectTo: function (o) {
          if (!o || !o.url) return;
          window.location.replace(local(o.url));
          if (o.success) o.success({ errMsg: 'redirectTo:ok' });
        },
        reLaunch: function (o) {
          if (!o || !o.url) return;
          window.location.replace(local(o.url));
          if (o.success) o.success({ errMsg: 'reLaunch:ok' });
        },
        switchTab: function (o) {
          if (!o || !o.url) return;
          window.location.href = local(o.url);
          if (o.success) o.success({ errMsg: 'switchTab:ok' });
        },
        navigateBack: function (o) {
          if (window.history.length > 1) window.history.back();
          else post({ fn: 'exit' });
          if (o && o.success) o.success({ errMsg: 'navigateBack:ok' });
        }
      };
      window.wx = api;
      window.addEventListener('online', function () {
        (api.__networkListeners || []).forEach(function (cb) {
          try { cb({ isConnected: true, networkType: 'wifi' }); } catch (e) { }
        });
      });
      window.addEventListener('offline', function () {
        (api.__networkListeners || []).forEach(function (cb) {
          try { cb({ isConnected: false, networkType: 'none' }); } catch (e) { }
        });
      });
    })();
    """
}

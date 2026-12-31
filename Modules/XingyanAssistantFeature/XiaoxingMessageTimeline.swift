import SwiftUI
import UIKit

struct XiaoxingTimelineItem: Identifiable, Equatable {
    static let typingID = UUID(
        uuidString: "00000000-0000-0000-0000-0000000000A1"
    )!

    let id: UUID
    let entry: XiaoxingChatEntry?
    let isTyping: Bool
}

final class XiaoxingTimelineHostController: UIViewController {
    let collectionController: UICollectionViewController

    init(layout: UICollectionViewLayout) {
        collectionController = UICollectionViewController(
            collectionViewLayout: layout
        )
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        addChild(collectionController)
        let collection = collectionController.view!
        collection.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collection)
        NSLayoutConstraint.activate([
            collection.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),
            collection.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),
            collection.topAnchor.constraint(equalTo: view.topAnchor),
            collection.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        collectionController.didMove(toParent: self)
    }
}

private final class XiaoxingTimelineHostCell: UICollectionViewCell {
    override func prepareForReuse() {
        super.prepareForReuse()
        contentConfiguration = nil
    }

    func setRootView(_ rootView: AnyView) {
        clipsToBounds = false
        contentView.clipsToBounds = false
        contentConfiguration = UIHostingConfiguration { rootView }
            .margins(.all, 0)
            .background(.clear)
    }
}

private enum XiaoxingTimelineMetrics {
    static func textFont() -> UIFont {
        UIFontMetrics(forTextStyle: .body).scaledFont(
            for: .systemFont(ofSize: 16, weight: .regular)
        )
    }

    static func textHeight(
        _ text: String,
        width: CGFloat,
        lineSpacing: CGFloat
    ) -> CGFloat {
        guard !text.isEmpty else { return 0 }
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        paragraph.lineSpacing = lineSpacing
        let bounds = (text as NSString).boundingRect(
            with: CGSize(
                width: max(40, width),
                height: .greatestFiniteMagnitude
            ),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [
                .font: textFont(),
                .paragraphStyle: paragraph
            ],
            context: nil
        )
        return ceil(bounds.height)
    }

    static func rowHeight(
        for item: XiaoxingTimelineItem,
        width: CGFloat,
        hasLocalImage: Bool
    ) -> CGFloat {
        if item.isTyping { return 56 }
        guard let entry = item.entry else { return 1 }
        let safeWidth = max(260, width)
        if entry.role == "user" {
            let textWidth = max(80, safeWidth - 104)
            let measured = textHeight(
                entry.text,
                width: textWidth,
                lineSpacing: 0
            )
            var content = measured
            if hasLocalImage {
                content += 149
            } else if entry.attachmentTitle != nil {
                content += 33
            }
            return ceil(16 + 20 + content + 5 + 13)
        }

        let textWidth = max(100, safeWidth - 126)
        let measured = textHeight(
            entry.text,
            width: textWidth,
            lineSpacing: 3
        )
        var content = measured + 22
        if let cap = entry.capability, !cap.isEmpty {
            content += 29
        }
        if entry.attachmentTitle != nil {
            content += 34
        }
        return ceil(16 + content + 34)
    }
}

private struct XiaoxingTimelineRow: View {
    @Environment(\.colorScheme) private var scheme

    let item: XiaoxingTimelineItem
    let localImage: UIImage?
    let liked: Bool
    let disliked: Bool
    let onCopy: (UUID) -> Void
    let onRegenerate: (UUID) -> Void
    let onLike: (UUID) -> Void
    let onDislike: (UUID) -> Void
    let onRead: (UUID) -> Void
    let onShare: (UUID) -> Void

    private let accent = Color(hex: 0x5668FF)
    private let accentEnd = Color(hex: 0x855CFF)

    var body: some View {
        Group {
            if item.isTyping {
                typingRow
            } else if let entry = item.entry {
                if entry.role == "user" {
                    HStack(alignment: .top, spacing: 0) {
                        Spacer(minLength: 44)
                        userMessage(entry)
                    }
                } else {
                    HStack(alignment: .top, spacing: 8) {
                        XiaoxingOrbMark(size: 30)
                        assistantMessage(entry)
                        Spacer(minLength: 20)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var typingRow: some View {
        HStack(spacing: 8) {
            XiaoxingOrbMark(size: 30)
            HStack(spacing: 8) {
                XiaoxingTypingIndicator()
                Text(Tr("小星正在准备"))
                    .font(systemTextFont(
                        12.5,
                        .regular,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(C.subLabel)
            }
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(
                XiaoxingGlassSurface(
                    clear: true,
                    tint: UIColor(accent)
                )
                .clipShape(Capsule(style: .continuous))
            )
            .overlay {
                Capsule(style: .continuous)
                    .stroke(
                        Color.white.opacity(
                            scheme == .dark ? 0.12 : 0.46
                        ),
                        lineWidth: 0.55
                    )
            }
            Spacer(minLength: 0)
        }
    }

    private func userMessage(
        _ entry: XiaoxingChatEntry
    ) -> some View {
        VStack(alignment: .trailing, spacing: 5) {
            VStack(alignment: .trailing, spacing: 7) {
                if let attachment = entry.attachmentTitle {
                    if let image = localImage {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(
                                width: min(
                                    210,
                                    max(160, L.width - 170)
                                ),
                                height: 142
                            )
                            .clipShape(
                                RoundedRectangle(
                                    cornerRadius: 15,
                                    style: .continuous
                                )
                            )
                            .overlay {
                                RoundedRectangle(
                                    cornerRadius: 15,
                                    style: .continuous
                                )
                                .stroke(
                                    Color.white.opacity(0.30),
                                    lineWidth: 0.6
                                )
                            }
                    } else {
                        HStack(spacing: 6) {
                            Image(systemName: "paperclip")
                                .font(.system(size: 11, weight: .semibold))
                            Text(attachment)
                                .font(systemTextFont(
                                    12,
                                    .medium,
                                    relativeTo: .caption1
                                ))
                                .lineLimit(1)
                        }
                        .foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 9)
                        .frame(height: 26)
                        .background(
                            Color.white.opacity(0.16),
                            in: Capsule()
                        )
                    }
                }
                Text(entry.text)
                    .font(systemTextFont(
                        16,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.trailing)
                    .textSelection(.enabled)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                LinearGradient(
                    colors: [
                        Color(hex: 0x62B4FF),
                        Color(hex: 0x4F7BFF),
                        Color(hex: 0x5A4FE0)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: UnevenRoundedRectangle(
                    topLeadingRadius: 20,
                    bottomLeadingRadius: 20,
                    bottomTrailingRadius: 6,
                    topTrailingRadius: 20,
                    style: .continuous
                )
            )
            .overlay {
                UnevenRoundedRectangle(
                    topLeadingRadius: 20,
                    bottomLeadingRadius: 20,
                    bottomTrailingRadius: 6,
                    topTrailingRadius: 20,
                    style: .continuous
                )
                .stroke(
                    Color.white.opacity(0.22),
                    lineWidth: 0.55
                )
            }

            Text(Self.shortTime(entry.at))
                .font(.system(size: 10.5, weight: .regular))
                .foregroundStyle(C.subLabel.opacity(0.72))
        }
    }

    private func assistantMessage(
        _ entry: XiaoxingChatEntry
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let capability = entry.capability,
               !capability.isEmpty {
                HStack(spacing: 5) {
                    Image(systemName: "sparkle")
                        .font(.system(size: 9, weight: .semibold))
                    Text(capability)
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(accent)
                .padding(.horizontal, 8)
                .frame(height: 23)
                .background(
                    accent.opacity(scheme == .dark ? 0.16 : 0.08),
                    in: Capsule()
                )
            }

            if let attachment = entry.attachmentTitle {
                HStack(spacing: 6) {
                    Image(systemName: "paperclip")
                    Text(attachment).lineLimit(1)
                }
                .font(systemTextFont(
                    12,
                    .medium,
                    relativeTo: .caption1
                ))
                .foregroundStyle(C.subLabel)
                .padding(.horizontal, 10)
                .frame(height: 28)
                .background(C.fieldBg, in: Capsule())
            }

            Text(Self.renderedMarkdown(entry.text))
                .font(systemTextFont(
                    16,
                    .regular,
                    relativeTo: .body
                ))
                .foregroundStyle(C.label)
                .lineSpacing(3)
                .textSelection(.enabled)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background {
                    XiaoxingGlassSurface(
                        clear: true,
                        tint: UIColor(accent)
                    )
                    .clipShape(
                        UnevenRoundedRectangle(
                        topLeadingRadius: 6,
                        bottomLeadingRadius: 20,
                        bottomTrailingRadius: 20,
                        topTrailingRadius: 20,
                        style: .continuous
                        )
                    )
                }
                .overlay {
                    UnevenRoundedRectangle(
                        topLeadingRadius: 6,
                        bottomLeadingRadius: 20,
                        bottomTrailingRadius: 20,
                        topTrailingRadius: 20,
                        style: .continuous
                    )
                    .stroke(
                        Color.white.opacity(
                            scheme == .dark ? 0.12 : 0.46
                        ),
                        lineWidth: 0.55
                    )
                }

            HStack(spacing: 0) {
                XiaoxingMessageActionButton(
                    symbol: "doc.on.doc",
                    label: Tr("复制")
                ) {
                    onCopy(entry.id)
                }
                XiaoxingMessageActionButton(
                    symbol: "arrow.clockwise",
                    label: Tr("重新生成")
                ) {
                    onRegenerate(entry.id)
                }
                XiaoxingMessageActionButton(
                    symbol: liked
                        ? "hand.thumbsup.fill"
                        : "hand.thumbsup",
                    label: Tr("有帮助"),
                    active: liked
                ) {
                    onLike(entry.id)
                }
                XiaoxingMessageActionButton(
                    symbol: disliked
                        ? "hand.thumbsdown.fill"
                        : "hand.thumbsdown",
                    label: Tr("还需改进"),
                    active: disliked
                ) {
                    onDislike(entry.id)
                }
                XiaoxingMessageActionButton(
                    symbol: "speaker.wave.2",
                    label: Tr("朗读")
                ) {
                    onRead(entry.id)
                }
                XiaoxingMessageActionButton(
                    symbol: "square.and.arrow.up",
                    label: Tr("分享")
                ) {
                    onShare(entry.id)
                }
            }
            .padding(.leading, 2)
        }
    }

    private static let clockFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static func shortTime(_ date: Date) -> String {
        clockFormatter.string(from: date)
    }

    private static func renderedMarkdown(_ text: String) -> AttributedString {
        var options = AttributedString.MarkdownParsingOptions()
        options.interpretedSyntax = .inlineOnlyPreservingWhitespace
        options.failurePolicy = .returnPartiallyParsedIfPossible
        return (
            try? AttributedString(
                markdown: text,
                options: options
            )
        ) ?? AttributedString(text)
    }
}

struct XiaoxingMessageTimeline: UIViewControllerRepresentable {
    let items: [XiaoxingTimelineItem]
    let localImages: [UUID: UIImage]
    let liked: Set<UUID>
    let disliked: Set<UUID>
    let dark: Bool
    let scrollToBottomToken: UUID
    let onCopy: (UUID) -> Void
    let onRegenerate: (UUID) -> Void
    let onLike: (UUID) -> Void
    let onDislike: (UUID) -> Void
    let onRead: (UUID) -> Void
    let onShare: (UUID) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(
        context: Context
    ) -> XiaoxingTimelineHostController {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        layout.estimatedItemSize = .zero

        let host = XiaoxingTimelineHostController(layout: layout)
        let controller = host.collectionController
        let collection = controller.collectionView!
        let style: UIUserInterfaceStyle = dark ? .dark : .light
        controller.overrideUserInterfaceStyle = style
        collection.overrideUserInterfaceStyle = style
        controller.view.backgroundColor = .clear
        collection.backgroundColor = .clear
        collection.contentInsetAdjustmentBehavior = .never
        collection.alwaysBounceVertical = true
        collection.alwaysBounceHorizontal = false
        collection.isDirectionalLockEnabled = true
        collection.showsVerticalScrollIndicator = false
        collection.keyboardDismissMode = .interactive
        collection.delaysContentTouches = false
        collection.canCancelContentTouches = true
        collection.allowsSelection = false
        collection.scrollsToTop = true
        collection.isPrefetchingEnabled = true
        collection.delegate = context.coordinator
        collection.prefetchDataSource = context.coordinator

        let registration = UICollectionView.CellRegistration<
            XiaoxingTimelineHostCell,
            UUID
        > { [weak coordinator = context.coordinator] cell, _, id in
            guard let coordinator,
                  let item = coordinator.lookup[id] else { return }
            cell.setRootView(coordinator.rowView(for: item))
            cell.backgroundConfiguration = .clear()
            cell.backgroundColor = .clear
            cell.clipsToBounds = false
            cell.contentView.clipsToBounds = false
        }
        let dataSource = UICollectionViewDiffableDataSource<Int, UUID>(
            collectionView: collection
        ) { collection, indexPath, id in
            collection.dequeueConfiguredReusableCell(
                using: registration,
                for: indexPath,
                item: id
            )
        }
        context.coordinator.dataSource = dataSource
        context.coordinator.collection = collection
        context.coordinator.apply(items, animated: false)
        context.coordinator.scrollToBottom(animated: false)
        return host
    }

    func updateUIViewController(
        _ controller: XiaoxingTimelineHostController,
        context: Context
    ) {
        context.coordinator.parent = self
        let style: UIUserInterfaceStyle = dark ? .dark : .light
        controller.overrideUserInterfaceStyle = style
        controller.collectionController.collectionView?
            .overrideUserInterfaceStyle = style
        context.coordinator.apply(items, animated: false)
        if context.coordinator.lastScrollToken != scrollToBottomToken {
            context.coordinator.lastScrollToken = scrollToBottomToken
            context.coordinator.scrollToBottom(animated: false)
        }
    }

    final class Coordinator: NSObject,
                             UICollectionViewDelegateFlowLayout,
                             UICollectionViewDataSourcePrefetching {
        var parent: XiaoxingMessageTimeline
        var lookup: [UUID: XiaoxingTimelineItem] = [:]
        var signatures: [UUID: String] = [:]
        var order: [UUID] = []
        var rowSizes: [UUID: CGFloat] = [:]
        var pending: [XiaoxingTimelineItem]?
        var lastScrollToken: UUID?
        private var lastWidth: CGFloat = 0
        private var prewarmScheduled = false
        weak var collection: UICollectionView?
        var dataSource: UICollectionViewDiffableDataSource<Int, UUID>?

        init(parent: XiaoxingMessageTimeline) {
            self.parent = parent
        }

        func rowView(for item: XiaoxingTimelineItem) -> AnyView {
            AnyView(
                XiaoxingTimelineRow(
                    item: item,
                    localImage: item.entry.flatMap {
                        parent.localImages[$0.id]
                    },
                    liked: item.entry.map {
                        parent.liked.contains($0.id)
                    } ?? false,
                    disliked: item.entry.map {
                        parent.disliked.contains($0.id)
                    } ?? false,
                    onCopy: parent.onCopy,
                    onRegenerate: parent.onRegenerate,
                    onLike: parent.onLike,
                    onDislike: parent.onDislike,
                    onRead: parent.onRead,
                    onShare: parent.onShare
                )
            )
        }

        func apply(
            _ next: [XiaoxingTimelineItem],
            animated: Bool
        ) {
            guard let collection, let dataSource else { return }
            let width = resolvedWidth(collection)
            if lastWidth > 1, abs(width - lastWidth) > 0.5 {
                lastWidth = width
                rowSizes.removeAll()
                collection.collectionViewLayout.invalidateLayout()
            } else if lastWidth == 0 {
                lastWidth = width
            }
            var seen = Set<UUID>()
            let unique = next.filter { seen.insert($0.id).inserted }
            let nextOrder = unique.map(\.id)
            var nextLookup: [UUID: XiaoxingTimelineItem] = [:]
            nextLookup.reserveCapacity(unique.count)
            for item in unique { nextLookup[item.id] = item }
            var nextSignatures: [UUID: String] = [:]
            nextSignatures.reserveCapacity(unique.count)
            for item in unique {
                if let old = lookup[item.id], old == item,
                   let cached = signatures[item.id] {
                    nextSignatures[item.id] = cached
                } else {
                    nextSignatures[item.id] = signature(for: item)
                }
            }

            guard nextOrder != order || nextSignatures != signatures else {
                if let pending {
                    self.pending = nil
                    apply(pending, animated: false)
                }
                return
            }
            if !order.isEmpty,
               collection.isDragging || collection.isTracking
                || collection.isDecelerating,
               unique.count < order.count {
                pending = unique
                return
            }

            let oldIDs = Set(order)
            let isAppend: Bool = {
                guard nextOrder.count > order.count else { return false }
                return Array(nextOrder.prefix(order.count)) == order
            }()
            let wasNearBottom = isNearBottom(collection)
            let changed = nextOrder.filter {
                signatures[$0] != nextSignatures[$0]
            }
            if changed.isEmpty, !isAppend {
                rowSizes.removeAll()
            } else {
                for id in changed { rowSizes.removeValue(forKey: id) }
            }

            lookup = nextLookup
            signatures = nextSignatures
            order = nextOrder
            rowSizes = rowSizes.filter { nextLookup[$0.key] != nil }
            pending = nil

            var snapshot = NSDiffableDataSourceSnapshot<Int, UUID>()
            snapshot.appendSections([0])
            snapshot.appendItems(nextOrder)
            if !changed.isEmpty { snapshot.reloadItems(changed) }
            dataSource.apply(
                snapshot,
                animatingDifferences: animated && !isAppend
            ) { [weak self, weak collection] in
                guard let self, let collection else { return }
                collection.layoutIfNeeded()
                self.prewarmVisibleRunway(in: collection)
                if wasNearBottom || isAppend {
                    self.scrollToBottom(animated: false)
                }
                if let pending = self.pending {
                    self.pending = nil
                    self.apply(pending, animated: false)
                }
            }
        }

        func signature(for item: XiaoxingTimelineItem) -> String {
            if item.isTyping { return "typing" }
            guard let entry = item.entry else { return "empty" }
            let hasImage = parent.localImages[entry.id] != nil
            let liked = parent.liked.contains(entry.id)
            let disliked = parent.disliked.contains(entry.id)
            return [
                entry.id.uuidString,
                entry.role,
                String(entry.text.hashValue),
                entry.capability ?? "",
                entry.attachmentTitle ?? "",
                hasImage ? "img" : "noimg",
                liked ? "up" : "",
                disliked ? "down" : "",
                parent.dark ? "dark" : "light"
            ].joined(separator: "|")
        }

        func collectionView(
            _ collectionView: UICollectionView,
            layout collectionViewLayout: UICollectionViewLayout,
            sizeForItemAt indexPath: IndexPath
        ) -> CGSize {
            let width = resolvedWidth(collectionView)
            guard indexPath.item < order.count,
                  let item = lookup[order[indexPath.item]] else {
                return CGSize(width: width, height: 1)
            }
            return CGSize(
                width: width,
                height: rowHeight(for: item, width: width)
            )
        }

        func collectionView(
            _ collectionView: UICollectionView,
            prefetchItemsAt indexPaths: [IndexPath]
        ) {
            let width = resolvedWidth(collectionView)
            for path in indexPaths {
                guard path.item >= 0, path.item < order.count,
                      let item = lookup[order[path.item]] else {
                    continue
                }
                _ = rowHeight(for: item, width: width)
            }
        }

        func collectionView(
            _ collectionView: UICollectionView,
            cancelPrefetchingForItemsAt indexPaths: [IndexPath]
        ) {
            // Height-only prefetch is synchronous and bounded; cancelling only
            // avoids future speculative work without mutating the live rows.
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            schedulePrewarm(in: scrollView as? UICollectionView)
        }

        func scrollViewDidEndDragging(
            _ scrollView: UIScrollView,
            willDecelerate decelerate: Bool
        ) {
            if !decelerate { flushPending() }
        }

        func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
            flushPending()
        }

        func scrollToBottom(animated: Bool) {
            guard let collection, !order.isEmpty,
                  collection.numberOfItems(inSection: 0) > 0 else {
                return
            }
            collection.layoutIfNeeded()
            let last = IndexPath(
                item: max(0, order.count - 1),
                section: 0
            )
            collection.scrollToItem(
                at: last,
                at: .bottom,
                animated: animated
            )
        }

        private func isNearBottom(_ collection: UICollectionView) -> Bool {
            let maxOffset = max(
                -collection.adjustedContentInset.top,
                collection.contentSize.height
                    - collection.bounds.height
                    + collection.adjustedContentInset.bottom
            )
            return maxOffset - collection.contentOffset.y < 72
        }

        private func rowHeight(
            for item: XiaoxingTimelineItem,
            width: CGFloat
        ) -> CGFloat {
            if let cached = rowSizes[item.id] { return cached }
            let hasImage = item.entry.flatMap {
                parent.localImages[$0.id]
            } != nil
            let height = XiaoxingTimelineMetrics.rowHeight(
                for: item,
                width: width,
                hasLocalImage: hasImage
            )
            rowSizes[item.id] = height
            return height
        }

        private func prewarmVisibleRunway(
            in collection: UICollectionView
        ) {
            let visible = collection.indexPathsForVisibleItems
            guard let first = visible.map(\.item).min(),
                  let last = visible.map(\.item).max(),
                  !order.isEmpty else { return }
            let width = resolvedWidth(collection)
            let lower = max(0, first - 20)
            let upper = min(order.count - 1, last + 20)
            guard lower <= upper else { return }
            for index in lower...upper {
                guard let item = lookup[order[index]] else { continue }
                _ = rowHeight(for: item, width: width)
            }
        }

        private func schedulePrewarm(
            in collection: UICollectionView?
        ) {
            guard let collection, !prewarmScheduled else { return }
            prewarmScheduled = true
            DispatchQueue.main.async { [weak self, weak collection] in
                guard let self, let collection else { return }
                self.prewarmScheduled = false
                self.prewarmVisibleRunway(in: collection)
            }
        }

        private func flushPending() {
            guard let pending else { return }
            self.pending = nil
            apply(pending, animated: false)
        }

        private func resolvedWidth(
            _ collection: UICollectionView
        ) -> CGFloat {
            if collection.bounds.width > 20 {
                return collection.bounds.width
            }
            return max(320, L.width)
        }
    }
}

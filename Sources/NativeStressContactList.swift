import SwiftUI
import UIKit

final class NativeStressContactListController {
    fileprivate weak var collection: UICollectionView?
    fileprivate var sectionCounts: [Int] = []
    fileprivate var utilityHeight: CGFloat = 0
    fileprivate var rowHeight: CGFloat = 56
    fileprivate var headerHeight: CGFloat = 27

    func scroll(to contactSection: Int, animated: Bool = false) {
        guard let collection,
              contactSection >= 0,
              contactSection < sectionCounts.count else { return }
        collection.layoutIfNeeded()
        var contentY = utilityHeight
        if contactSection > 0 {
            for index in 0..<contactSection {
                contentY += headerHeight
                    + CGFloat(sectionCounts[index]) * rowHeight
            }
        }
        let topInset = collection.adjustedContentInset.top
        let minimumY = -topInset
        let maximumY = max(
            minimumY,
            collection.contentSize.height
                + collection.adjustedContentInset.bottom
                - collection.bounds.height
        )
        let targetY = min(
            maximumY,
            max(minimumY, contentY - topInset)
        )
        collection.setContentOffset(
            CGPoint(x: collection.contentOffset.x, y: targetY),
            animated: animated
        )
    }
}

struct NativeStressContactList: UIViewRepresentable {
    let sections: [ContactSection]
    let controller: NativeStressContactListController
    let topInset: CGFloat
    let bottomInset: CGFloat
    let rowHeight: CGFloat
    let headerHeight: CGFloat
    let utilityHeight: CGFloat
    let onScroll: (CGFloat) -> Void
    let onOpen: (User) -> Void
    let utility: () -> AnyView
    let row: (User) -> AnyView

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIView(context: Context) -> UICollectionView {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        layout.sectionInset = .zero

        let collection = UICollectionView(
            frame: .zero,
            collectionViewLayout: layout
        )
        collection.backgroundColor = .clear
        collection.alwaysBounceVertical = true
        collection.keyboardDismissMode = .interactive
        collection.delaysContentTouches = false
        collection.canCancelContentTouches = true
        collection.isPrefetchingEnabled = true
        collection.contentInsetAdjustmentBehavior = .never
        collection.showsVerticalScrollIndicator = true
        collection.dataSource = context.coordinator
        collection.delegate = context.coordinator
        collection.prefetchDataSource = context.coordinator
        collection.register(
            NativeStressContactCell.self,
            forCellWithReuseIdentifier: NativeStressContactCell.reuseIdentifier
        )
        collection.register(
            NativeStressContactHeader.self,
            forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader,
            withReuseIdentifier: NativeStressContactHeader.reuseIdentifier
        )
        context.coordinator.attach(collection)
        context.coordinator.captureDataSignature()
        schedulePrewarm(collection, coordinator: context.coordinator)
        return collection
    }

    func updateUIView(_ collection: UICollectionView,
                      context: Context) {
        context.coordinator.parent = self
        context.coordinator.attach(collection)
        if context.coordinator.dataDidChange() {
            context.coordinator.captureDataSignature()
            collection.reloadData()
            collection.layoutIfNeeded()
        } else {
            collection.collectionViewLayout.invalidateLayout()
        }
        schedulePrewarm(collection, coordinator: context.coordinator)
    }

    private func schedulePrewarm(_ collection: UICollectionView,
                                 coordinator: Coordinator) {
        let total = sections.reduce(0) { $0 + $1.count }
        NativeScrollPrewarmer.schedule(
            collection,
            fingerprint: "stress-contacts:\(sections.count):\(total)",
            runway: { [weak collection, weak coordinator] in
                guard let collection, let coordinator else { return }
                coordinator.prewarmContactRunway(in: collection)
            }
        )
    }

    final class Coordinator: NSObject, UICollectionViewDataSource,
                             UICollectionViewDelegateFlowLayout,
                             UICollectionViewDataSourcePrefetching {
        var parent: NativeStressContactList
        private var dataSignature: [String] = []

        init(parent: NativeStressContactList) {
            self.parent = parent
        }

        func captureDataSignature() {
            dataSignature = signature
        }

        func dataDidChange() -> Bool {
            dataSignature != signature
        }

        private var signature: [String] {
            parent.sections.map {
                "\($0.letter):\($0.count):\($0.virtualStart ?? -1)"
            }
        }

        func attach(_ collection: UICollectionView) {
            parent.controller.collection = collection
            parent.controller.sectionCounts = parent.sections.map(\.count)
            parent.controller.utilityHeight = parent.utilityHeight
            parent.controller.rowHeight = parent.rowHeight
            parent.controller.headerHeight = parent.headerHeight
            collection.contentInset = UIEdgeInsets(
                top: parent.topInset,
                left: 0,
                bottom: parent.bottomInset,
                right: 0
            )
            collection.verticalScrollIndicatorInsets.top = parent.topInset
            collection.verticalScrollIndicatorInsets.bottom = parent.bottomInset
        }

        func numberOfSections(in collectionView: UICollectionView) -> Int {
            1 + parent.sections.count
        }

        func collectionView(_ collectionView: UICollectionView,
                            numberOfItemsInSection section: Int) -> Int {
            section == 0 ? 1 : parent.sections[section - 1].count
        }

        func collectionView(
            _ collectionView: UICollectionView,
            cellForItemAt indexPath: IndexPath
        ) -> UICollectionViewCell {
            let cell = collectionView.dequeueReusableCell(
                withReuseIdentifier: NativeStressContactCell.reuseIdentifier,
                for: indexPath
            ) as! NativeStressContactCell
            if indexPath.section == 0 {
                cell.setContent(parent.utility())
            } else if let user = parent.sections[indexPath.section - 1]
                .user(at: indexPath.item) {
                cell.setContent(parent.row(user))
            } else {
                cell.setContent(AnyView(Color.clear))
            }
            return cell
        }

        func collectionView(
            _ collectionView: UICollectionView,
            viewForSupplementaryElementOfKind kind: String,
            at indexPath: IndexPath
        ) -> UICollectionReusableView {
            let header = collectionView.dequeueReusableSupplementaryView(
                ofKind: kind,
                withReuseIdentifier: NativeStressContactHeader.reuseIdentifier,
                for: indexPath
            ) as! NativeStressContactHeader
            if indexPath.section > 0 {
                header.setTitle(parent.sections[indexPath.section - 1].letter)
            }
            return header
        }

        func collectionView(
            _ collectionView: UICollectionView,
            layout collectionViewLayout: UICollectionViewLayout,
            sizeForItemAt indexPath: IndexPath
        ) -> CGSize {
            CGSize(
                width: collectionView.bounds.width,
                height: indexPath.section == 0
                    ? parent.utilityHeight
                    : parent.rowHeight
            )
        }

        func collectionView(
            _ collectionView: UICollectionView,
            prefetchItemsAt indexPaths: [IndexPath]
        ) {
            for indexPath in indexPaths where indexPath.section > 0 {
                guard let user = parent.sections[indexPath.section - 1]
                    .user(at: indexPath.item),
                    !user.avatarPath.isEmpty else { continue }
                ImageStore.shared.prefetchImage(
                    user.avatarPath,
                    maxSide: 150
                )
            }
        }

        func prewarmContactRunway(in collection: UICollectionView) {
            let visible = collection.indexPathsForVisibleItems.sorted()
            var targets = Set<IndexPath>()
            if visible.isEmpty {
                if collection.numberOfSections > 1 {
                    let count = collection.numberOfItems(inSection: 1)
                    for item in 0..<min(count, 18) {
                        targets.insert(IndexPath(item: item, section: 1))
                    }
                }
            } else {
                for path in visible {
                    let count = collection.numberOfItems(
                        inSection: path.section
                    )
                    guard count > 0 else { continue }
                    let end = min(count - 1, path.item + 18)
                    if path.item <= end {
                        for item in path.item...end {
                            targets.insert(
                                IndexPath(
                                    item: item,
                                    section: path.section
                                )
                            )
                        }
                    }
                    let next = path.section + 1
                    if next < collection.numberOfSections {
                        let nextCount = collection.numberOfItems(
                            inSection: next
                        )
                        for item in 0..<min(nextCount, 4) {
                            targets.insert(
                                IndexPath(item: item, section: next)
                            )
                        }
                    }
                }
            }
            targets.subtract(visible)
            if !targets.isEmpty {
                collectionView(
                    collection,
                    prefetchItemsAt: targets.sorted()
                )
            }
        }

        func collectionView(
            _ collectionView: UICollectionView,
            layout collectionViewLayout: UICollectionViewLayout,
            referenceSizeForHeaderInSection section: Int
        ) -> CGSize {
            section == 0
                ? .zero
                : CGSize(
                    width: collectionView.bounds.width,
                    height: parent.headerHeight
                )
        }

        func collectionView(_ collectionView: UICollectionView,
                            didSelectItemAt indexPath: IndexPath) {
            collectionView.deselectItem(at: indexPath, animated: false)
            guard indexPath.section > 0,
                  let user = parent.sections[indexPath.section - 1]
                    .user(at: indexPath.item) else { return }
            parent.onOpen(user)
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            parent.onScroll(max(0, scrollView.contentOffset.y))
        }
    }
}

private final class NativeStressContactCell: UICollectionViewCell {
    static let reuseIdentifier = "NativeStressContactCell"

    func setContent(_ view: AnyView) {
        contentConfiguration = UIHostingConfiguration {
            view
        }
        .margins(.all, 0)
        .background(.clear)
    }
}

private final class NativeStressContactHeader: UICollectionReusableView {
    static let reuseIdentifier = "NativeStressContactHeader"

    private let label = UILabel()
    private var labelLeadingConstraint: NSLayoutConstraint?
    private var labelTrailingConstraint: NSLayoutConstraint?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(C.pageBg)
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = pfUIFont(13, .semibold)
        label.textColor = UIColor(C.subLabel)
        addSubview(label)
        let leading = label.leadingAnchor.constraint(
            equalTo: leadingAnchor,
            constant: 16
        )
        let trailing = label.trailingAnchor.constraint(
            lessThanOrEqualTo: trailingAnchor,
            constant: -12
        )
        labelLeadingConstraint = leading
        labelTrailingConstraint = trailing
        NSLayoutConstraint.activate([
            leading,
            trailing,
            label.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setTitle(_ title: String) {
        label.text = title
    }

    override func layoutSubviews() {
        let safe = window?.safeAreaInsets ?? .zero
        labelLeadingConstraint?.constant = 16 + max(0, safe.left)
        labelTrailingConstraint?.constant = -12 - max(0, safe.right)
        super.layoutSubviews()
    }
}

import SwiftUI

struct DDCategoryTab: View {
    @ObservedObject private var store = DDStore.shared
    var onOpen: (DDProduct) -> Void
    var onSearch: () -> Void

    @State private var cate: String = ""

    @State private var tag: String = ""

    private var cats: [String] { ["全部"] + store.categories }

    private var byCate: [DDProduct] {
        store.gridProducts(category: cate.isEmpty || cate == "全部" ? nil : cate,
                           sellerScope: nil,
                           channel: 0)
    }
    private var list: [DDProduct] {
        guard !tag.isEmpty else { return byCate }
        return byCate.filter { $0.tags.contains(tag) }
    }

    private var chips: [String] {
        store.categoryTags(cate.isEmpty || cate == "全部" ? nil : cate)
    }

    var body: some View {
        HStack(spacing: 0) {

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    ForEach(cats, id: \.self) { c in
                        let on = (c == "全部" && cate.isEmpty) || c == cate
                        Button {
                            SystemHaptics.selection()
                            withAnimation(.easeOut(duration: 0.18)) { cate = (c == "全部") ? "" : c; tag = "" }
                        } label: {
                            HStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                    .fill(on ? DDColor.blue : Color.clear)
                                    .frame(width: 3, height: 18)
                                Text(Tr(c))
                                    .font(pf(13.5, on ? .semibold : .regular))
                                    .foregroundColor(on ? DDColor.ink : DDColor.sub)
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .padding(.leading, 9).padding(.trailing, 8)
                            .frame(height: 50)
                            .frame(maxWidth: .infinity)
                            .background {
                                RoundedRectangle(
                                    cornerRadius: 14,
                                    style: .continuous
                                )
                                .fill(on ? DDColor.card : Color.clear)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(XDesignPressStyle(scale: 0.96))
                    }
                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 5)
            }

            .frame(width: 92)
            .background(DDColor.page)

            VStack(alignment: .leading, spacing: 10) {
                Button {
                    SystemHaptics.soft()
                    onSearch()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13.5, weight: .medium))
                            .foregroundColor(DDColor.sub)
                        Text(Tr("搜商品 / 品牌 / 分类"))
                            .font(pf(13.5)).foregroundColor(DDColor.sub)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 36)
                    .background(Capsule().fill(DDColor.fill))
                    .overlay(Capsule().stroke(DDColor.cardEdge, lineWidth: 0.5))
                    .contentShape(Rectangle())
                }
                .buttonStyle(XDesignPressStyle(scale: 0.985))

                HStack(spacing: 6) {
                    Text(Tr(cate.isEmpty ? "全部商品" : cate))
                        .font(pf(19, .semibold)).foregroundColor(DDColor.ink)
                    Text(String(list.count) + Tr(" 件"))
                        .font(pf(11.5)).foregroundColor(DDColor.sub)
                    Spacer(minLength: 0)
                }

                if !chips.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            chip(Tr("全部"), tag.isEmpty) { tag = "" }
                            ForEach(chips, id: \.self) { t in
                                chip(Tr(t), tag == t) { tag = (tag == t) ? "" : t }
                            }
                        }
                    }
                }

                if list.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "shippingbox")
                            .font(.system(size: 30)).foregroundColor(DDColor.weak)
                        Text(Tr("这个分类下暂时没有商品"))
                            .font(pf(13)).foregroundColor(DDColor.sub)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    NativeMallProductGrid(products: list, onOpen: onOpen)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(DDColor.page)
        }
    }

    private func chip(_ text: String, _ on: Bool, _ tap: @escaping () -> Void) -> some View {
        Button {
            SystemHaptics.selection()
            withAnimation(.easeOut(duration: 0.15)) { tap() }
        } label: {
            Text(text)
                .font(pf(12.5, on ? .semibold : .medium))
                .foregroundColor(on ? .white : DDColor.ink)
                .padding(.horizontal, 11).frame(height: 26)
                .background(Capsule().fill(on ? DDColor.blue : DDColor.fill))
                .overlay {
                    Capsule()
                        .stroke(
                            on ? Color.clear : DDColor.cardEdge,
                            lineWidth: 0.5
                        )
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(XDesignPressStyle(scale: 0.94))
    }
}

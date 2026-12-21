import SwiftUI

private struct MomentNoticeNativeItem: Identifiable, Equatable {
    let id: String
    let notice: MomentNotice
    let signature: String
}

struct MomentNoticesView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    var onOpen: ((MomentNotice) -> Void)? = nil

    @State private var loading = true

    @State private var confirmClear = false
    @AppStorage("momentNoticesClearedAt") private var clearedAt: Double = 0

    var body: some View {
        ZStack {
            C.pageBg.ignoresSafeArea()
            VStack(spacing: 0) {
                NavBar(title: Tr("消息列表"), back: { dismiss() }) {
                    if !items.isEmpty {
                        Button { confirmClear = true } label: {
                            Text(Tr("清空")).font(pf(15)).foregroundColor(C.subLabel)
                                .frame(height: 40).padding(.horizontal, 10)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                if loading && items.isEmpty {
                    Spacer(minLength: 0)
                    ProgressView()
                    Spacer(minLength: 0)
                } else if items.isEmpty {
                    Spacer(minLength: 0)
                    VStack(spacing: 12) {
                        Image(systemName: "bell.slash")
                            .font(.system(size: 34))
                            .foregroundColor(C.time)
                        Text(Tr("还没有人赞过或评论过你的朋友圈"))
                            .font(pf(14))
                            .foregroundColor(C.subLabel)
                    }
                    Spacer(minLength: 0)
                } else {
                    NativeStaticList(
                        items: nativeItems,
                        dark: nil,
                        signature: \.signature
                    ) { item in
                        row(item.notice)
                    }
                    .background(C.pageBg)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .swipeBack(onBack: { dismiss() })
        .task { await load() }
        .alert(Tr("清空消息列表？"), isPresented: $confirmClear) {
            Button(Tr("取消"), role: .cancel) { }
            Button(Tr("清空"), role: .destructive) {
                Task { @MainActor in
                    if let error = await API.shared.clearMomentNotices() {
                        app.show(error)
                        return
                    }
                    withAnimation(.easeOut(duration: 0.2)) {
                        clearedAt = Date().timeIntervalSince1970
                    }
                    await app.refreshMomentNotices()
                    app.clearMomentNoticeUnread()
                    app.show(Tr("消息列表已清空"))
                }
            }
        } message: {
            Text(Tr("清空后这一页不再显示之前那些赞和评论；新的消息还会照常进来。"))
        }
    }

    private var items: [MomentNotice] {
        MomentNotice.visible(app.momentNotices, clearedAt: clearedAt)
    }

    private var nativeItems: [MomentNoticeNativeItem] {
        items.map { notice in
            MomentNoticeNativeItem(
                id: notice.id,
                notice: notice,
                signature: [
                    notice.id,
                    notice.kind ?? "",
                    notice.name ?? "",
                    notice.avatar ?? "",
                    notice.text ?? "",
                    notice.preview ?? "",
                    notice.thumb ?? "",
                    notice.at ?? "",
                    notice.deleted == true ? "deleted" : "live"
                ].joined(separator: "|")
            )
        }
    }

    private func row(_ n: MomentNotice) -> some View {
        Button {

            if n.deleted == true {
                app.show(Tr("这条动态已经删除了"))
            } else {
                onOpen?(n)
            }
        } label: {
            HStack(alignment: .top, spacing: 11) {
                RemoteImage(path: n.avatar ?? "", mode: .fill, maxSide: 200)
                    .frame(width: 43, height: 43)
                    .clipShape(RoundedRectangle(cornerRadius: 21.5, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Text(n.name ?? "")
                            .font(pf(15, .medium))
                            .foregroundColor(C.link)
                            .lineLimit(1)
                        Text(actionText(n))
                            .font(pf(14))
                            .foregroundColor(C.label)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(TimeFmt.ago(n.at))
                            .font(pf(12))
                            .foregroundColor(C.time)
                            .fixedSize()
                    }
                    if let t = n.text, !t.isEmpty {

                        Text(t)
                            .font(pf(14))
                            .foregroundColor(C.label)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let p = n.preview, !p.isEmpty {
                        Text(p)
                            .font(pf(12.5))
                            .foregroundColor(C.subLabel)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }

                if let thumb = n.thumb, !thumb.isEmpty {
                    RemoteImage(path: thumb, mode: .fill, maxSide: 260)
                        .frame(width: 44, height: 44)
                        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
            }
            .padding(.leading, 22)
            .padding(.trailing, 20)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                Task { await remove(n) }
            } label: {
                Label(Tr("删除这条通知"), systemImage: "trash")
            }
        }
        .background(C.pageBg)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(C.hairline)
                .frame(height: 0.5)
                .padding(.leading, 76)
        }
    }

    private func actionText(_ n: MomentNotice) -> String {
        n.actionTitle
    }

    private func load() async {
        _ = await app.refreshMomentNotices()
        loading = false
        app.clearMomentNoticeUnread()

        await API.shared.markMomentNoticesSeen()
    }

    @MainActor
    private func remove(_ notice: MomentNotice) async {
        if let error = await API.shared.deleteMomentNotice(id: notice.id) {
            app.show(error)
            return
        }
        await app.refreshMomentNotices()
        app.show(Tr("已删除"))
    }

}

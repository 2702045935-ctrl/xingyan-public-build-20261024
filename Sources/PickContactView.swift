import SwiftUI

struct PickContactView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    var onPick: (User) -> Void
    var onCancel: (() -> Void)?
    var showsCancelButton: Bool

    @State private var keyword = ""

    init(
        onPick: @escaping (User) -> Void,
        onCancel: (() -> Void)? = nil,
        showsCancelButton: Bool = true
    ) {
        self.onPick = onPick
        self.onCancel = onCancel
        self.showsCancelButton = showsCancelButton
    }

    private var list: [User] {
        let me = app.me?.id ?? ""
        let base = app.contacts.filter { $0.id != me }
        let k = keyword.trimmingCharacters(in: .whitespaces)
        guard !k.isEmpty else { return base }
        return base.filter {
            $0.name.contains(k) || (($0.username ?? "").contains(k))
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                SearchBoxCenter(text: $keyword)
                    .padding(.horizontal, 8)
                    .padding(.top, 8)
                    .padding(.bottom, 6)

                List(list) { u in
                    Button {
                        onPick(u)
                        close()
                    } label: {
                        HStack(spacing: 10) {
                            Avatar(path: u.avatarPath, size: 40, radius: 4)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(u.name)
                                    .nicknameStyle(.contact)
                                    .foregroundColor(C.label)
                                if let un = u.username, !un.isEmpty {
                                    Text(un)
                                        .font(pf(12.5))
                                        .foregroundColor(C.subLabel)
                                }
                            }
                            Spacer(minLength: 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(C.cardBg)
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(C.pageBg)

                if list.isEmpty {
                    Text(Tr("没有找到联系人"))
                        .font(pf(14))
                        .foregroundColor(C.subLabel)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                }
            }
            .background(C.pageBg.ignoresSafeArea())
            .navigationTitle(Tr("选择联系人"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if showsCancelButton {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(Tr("取消")) { close() }
                    }
                }
            }
        }
    }

    private func close() {
        if let onCancel {
            onCancel()
        } else {
            dismiss()
        }
    }
}

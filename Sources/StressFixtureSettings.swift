import SwiftUI

struct StressFixtureSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("XINGYAN_MOMENT_STRESS") private var momentCount = 0

    private let presets: [(Int, String)] = [
        (0, "关闭"),
        (10_000, "1 万"),
        (100_000, "10 万"),
        (300_000, "30 万"),
        (500_000, "50 万"),
        (1_000_000, "100 万"),
        (3_000_000, "300 万"),
        (5_000_000, "500 万"),
        (7_000_000, "700 万上限")
    ]

    var body: some View {
        List {
            Section {
                ForEach(presets, id: \.0) { value, title in
                    Button {
                        momentCount = value
                    } label: {
                        HStack {
                            Text(title)
                                .foregroundStyle(.primary)
                            Spacer()
                            if momentCount == value {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(CheckmarkVisual.blue)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(XDesignPressStyle())
                }
            } header: {
                Text(Tr("生活圈压力夹"))
            } footer: {
                Text(Tr("选择后退出并重新打开 App 生效。压力夹只使用本机虚拟数据，不会写入服务端或污染正常生活圈。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("性能压力夹"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(Tr("完成")) { dismiss() }
                    .buttonStyle(.borderless)
            }
        }
    }
}

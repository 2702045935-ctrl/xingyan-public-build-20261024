import SwiftUI

struct LoginDevicesView: View {
    @EnvironmentObject var app: AppState

    @State private var list: [API.LoginDevice] = []
    @State private var loading = true
    @State private var askDelete: API.LoginDevice?
    @State private var busy = false

    var body: some View {
        List {
            Section {
                Text(Tr("你的账号在以下设备中登录过。移除设备后，该设备下次登录需要重新验证。"))
                    .font(pf(13))
                    .foregroundStyle(.secondary)
            }

            if loading {
                Section {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text(Tr("正在加载…"))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
                }
            }

            if !currentDevices.isEmpty {
                Section {
                    ForEach(currentDevices, id: \.id) { device in
                        deviceRow(device)
                    }
                } header: {
                    Text(Tr("当前设备"))
                }
            }

            if !recentDevices.isEmpty {
                Section {
                    ForEach(recentDevices, id: \.id) { device in
                        deviceRow(device)
                            .swipeActions {
                                Button(role: .destructive) {
                                    askDelete = device
                                } label: {
                                    Label(Tr("移除"), systemImage: "trash")
                                }
                            }
                    }
                } header: {
                    Text(Tr("最近登录"))
                }
            }

            if !deadDevices.isEmpty {
                Section {
                    ForEach(deadDevices, id: \.id) { device in
                        deviceRow(device)
                            .swipeActions {
                                Button(role: .destructive) {
                                    askDelete = device
                                } label: {
                                    Label(Tr("移除"), systemImage: "trash")
                                }
                            }
                    }
                } header: {
                    Text(Tr("历史设备"))
                }
            }

            if !loading && list.isEmpty {
                Section {
                    Label(Tr("还没有设备记录"), systemImage: "iphone.slash")
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                NavigationLink {
                    PairApproveView()
                } label: {
                    Label(Tr("确认新设备登录"), systemImage: "checkmark.shield")
                }
                NavigationLink {
                    DevicesFaqView()
                } label: {
                    Label(Tr("常见问题"), systemImage: "questionmark.circle")
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("登录设备管理"))
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await load() }
        .hidesTabBar()
        .task { await load() }
        .confirmationDialog(Tr("移除这台设备？"),
                            isPresented: Binding(get: { askDelete != nil },
                                                 set: { if !$0 { askDelete = nil } }),
                            titleVisibility: .visible) {
            Button(Tr("移除"), role: .destructive) {
                if let d = askDelete { Task { await remove(d) } }
            }
            Button(Tr("取消"), role: .cancel) { askDelete = nil }
        } message: {
            Text(Tr("移除后，该设备下次登录需要进行安全验证。"))
        }
        .disabled(busy)
    }

    private func deviceRow(_ d: API.LoginDevice) -> some View {
        HStack(spacing: 12) {
            Image(systemName: deviceSymbol(d))
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(C.label)
                .frame(width: 36, height: 36)
                .background(
                    C.controlSurface,
                    in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title(d))
                        .font(pf(16.5, .medium))
                        .foregroundStyle(C.label)
                        .lineLimit(1)
                    if d.current == true {
                        Text(Tr("此设备"))
                            .font(pf(11, .semibold))
                            .foregroundStyle(C.green)
                            .padding(.horizontal, 7)
                            .frame(height: 20)
                            .background(C.green.opacity(0.10), in: Capsule())
                    }
                }
                if !deviceSub(d).isEmpty {
                    Text(deviceSub(d))
                        .font(pf(12.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                let time = wxTime(d.at)
                if !time.isEmpty {
                    Text(time)
                        .font(pf(11.5))
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }

    private func deviceSymbol(_ d: API.LoginDevice) -> String {
        switch (d.kind ?? "").lowercased() {
        case "tablet": return "ipad"
        case "desktop": return "laptopcomputer"
        default: return "iphone.gen3"
        }
    }

    private var currentDevices: [API.LoginDevice] {
        list.filter { $0.current == true }
    }

    private var recentDevices: [API.LoginDevice] {
        list.filter { $0.current != true && recent($0.at) }
    }

    private var deadDevices: [API.LoginDevice] {
        list.filter { $0.current != true && !recent($0.at) }
    }
    private func recent(_ ms: Double?) -> Bool {
        guard let ms = ms, ms > 0 else { return false }
        return Date().timeIntervalSince1970 - ms / 1000 < 30 * 24 * 3600
    }

    private func isIPAddress(_ value: String) -> Bool {
        let parts = value.split(separator: ".")
        if parts.count == 4,
           parts.allSatisfy({ Int($0).map { $0 >= 0 && $0 <= 255 } == true }) {
            return true
        }
        return value.contains(":") && !value.contains("%")
    }

    private func title(_ d: API.LoginDevice) -> String {
        let model = (d.model ?? "").trimmingCharacters(in: .whitespaces)
        if !model.isEmpty { return model }
        let raw = d.name ?? ""
        let name = raw.isEmpty ? "" : (raw.removingPercentEncoding ?? raw)
        if !name.trimmingCharacters(in: .whitespaces).isEmpty { return name }
        let dev = (d.device ?? "").trimmingCharacters(in: .whitespaces)
        if dev.isEmpty || isIPAddress(dev) {
            let kind = (d.kind ?? "").trimmingCharacters(in: .whitespaces)
            return (kind == "tablet" ? Tr("平板") : (kind == "desktop" ? Tr("电脑") : Tr("手机")))
                + " · " + Tr("历史登录设备")
        }
        return dev
    }

    private func deviceSub(_ d: API.LoginDevice) -> String {
        let kind = (d.kind ?? "").trimmingCharacters(in: .whitespaces)
        let os = (d.os ?? "").trimmingCharacters(in: .whitespaces)
        let ip = (d.ip ?? "").trimmingCharacters(in: .whitespaces)
        let province = (d.province ?? "").trimmingCharacters(in: .whitespaces)
        let raw = d.name ?? ""
        let name = (raw.isEmpty ? "" : (raw.removingPercentEncoding ?? raw))
            .trimmingCharacters(in: .whitespaces)
        var bits: [String] = []
        if !kind.isEmpty {
            bits.append(kind == "tablet" ? Tr("平板") : (kind == "desktop" ? Tr("电脑") : Tr("手机")))
        }
        if !os.isEmpty { bits.append(os) }
        if !province.isEmpty { bits.append(province) }
        if !name.isEmpty, name != title(d) { bits.append(name) }
        if !ip.isEmpty { bits.append("IP " + ip) }
        if bits.isEmpty { bits.append((d.device ?? "").trimmingCharacters(in: .whitespaces)) }
        return bits.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func wxTime(_ ms: Double?) -> String {
        guard let ms = ms, ms > 0 else { return "" }
        let d = Date(timeIntervalSince1970: ms / 1000)
        let cal = Calendar.current
        let c = cal.dateComponents([.year, .month, .day, .hour, .minute], from: d)
        let y = c.year ?? 0, mo = c.month ?? 1, da = c.day ?? 1
        let h24 = c.hour ?? 0, mi = c.minute ?? 0
        let part = h24 < 12 ? Tr("上午") : (h24 < 18 ? Tr("下午") : Tr("晚上"))
        var h = h24 % 12
        if h == 0 { h = 12 }
        let t = part + "\(h):" + String(format: "%02d", mi)
        let thisYear = cal.component(.year, from: Date())
        return y == thisYear ? "\(mo)月\(da)日 \(t)" : "\(y)年\(mo)月\(da)日 \(t)"
    }

    private func load() async {
        list = await API.shared.devices()
        loading = false
    }

    private func remove(_ d: API.LoginDevice) async {
        busy = true
        askDelete = nil
        if let err = await API.shared.removeDevice(id: d.id) {
            app.show(err)
        } else {
            app.show(Tr("已删除这台设备"))
            await load()
        }
        busy = false
    }
}

struct DevicesFaqView: View {
    private let qa: [(String, String)] = [
        ("怎么知道有没有别人登录我的账号？",
         "这一页会列出所有登录过的设备。不是你自己的设备，向左滑动后点「移除」，"
         + "并且尽快改一次登录密码。"),
        ("删掉设备以后，对方还能用吗？",
         "删掉记录以后，那台设备下次登录要重新做安全验证。想让它立刻下线，"
         + "最稳的办法是改一次登录密码。"),
        ("为什么同一个手机出现好几条？",
         "新版本会保留稳定的设备标识，一般不会重复。若还看到多条旧记录，"
         + "多半是早期版本只留下 IP 的历史设备，可以在「编辑」里清理。")
    ]

    var body: some View {
        List {
            Section {
                ForEach(qa.indices, id: \.self) { index in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(Tr(qa[index].0))
                            .font(pf(16, .semibold))
                            .foregroundStyle(.primary)
                        Text(Tr(qa[index].1))
                            .font(pf(14))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 5)
                }
            } footer: {
                Text(Tr("发现陌生设备时，请移除设备并立即修改登录密码。"))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(Tr("常见问题"))
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBar()
    }
}

import SwiftUI
import UIKit

@MainActor
final class TeenGameGuard: ObservableObject {
    @Published private(set) var checking = true
    @Published private(set) var blockReason: String?
    @Published private(set) var remaining = -1
    @Published private(set) var enabled = false

    private var status: API.TeenStatus?
    private var timerTask: Task<Void, Never>?

    private static let cacheKey = "xingyan.teen.game.guard"

    func begin() async {
        checking = true
        blockReason = nil
        if let cached = Self.cachedStatus() {
            apply(cached)
        }

        do {
            let fresh = try await API.shared.teen()
            Self.store(fresh)
            apply(fresh)
        } catch {
            // A cached status still enforces the last known parental limits.
        }
        checking = false
        if blockReason == nil && enabled {
            startTimer()
        }
    }

    func stop() {
        timerTask?.cancel()
        timerTask = nil
    }

    private func apply(_ value: API.TeenStatus) {
        status = value
        enabled = value.enabled == true
        remaining = value.left ?? -1

        guard enabled else {
            blockReason = nil
            stop()
            return
        }
        if (value.scopes ?? [:])["games"] == 0 {
            blockReason = Tr("家长已在未成年人模式中关闭游戏")
            stop()
            return
        }
        if value.locked == true {
            blockReason = value.lockReason?.isEmpty == false
                ? value.lockReason!
                : Tr("今天的使用时间已经用完")
            stop()
            return
        }
        if remaining == 0 {
            blockReason = Tr("今天的使用时间已经用完")
            stop()
            return
        }
        blockReason = nil
    }

    private func startTimer() {
        guard timerTask == nil else { return }
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                guard !Task.isCancelled, let self else { return }
                guard UIApplication.shared.applicationState == .active else {
                    continue
                }
                await self.consumeMinute()
            }
        }
    }

    private func consumeMinute() async {
        do {
            let fresh = try await API.shared.teenUsage(minutes: 1)
            Self.store(fresh)
            apply(fresh)
        } catch {
            guard remaining > 0 else { return }
            remaining -= 1
            if remaining == 0 {
                blockReason = Tr("今天的使用时间已经用完")
                stop()
            }
        }
    }

    private static func cachedStatus() -> API.TeenStatus? {
        guard let data = UserDefaults.standard.data(forKey: cacheKey) else {
            return nil
        }
        return try? JSONDecoder().decode(API.TeenStatus.self, from: data)
    }

    private static func store(_ value: API.TeenStatus) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults.standard.set(data, forKey: cacheKey)
    }
}

struct TeenGameBlockedView: View {
    let checking: Bool
    let reason: String?
    let remaining: Int
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color(hex: 0x0B0E17).ignoresSafeArea()
            VStack(spacing: 18) {
                if checking {
                    ProgressView()
                        .tint(.white)
                    Text(Tr("正在检查未成年人模式…"))
                        .font(pf(14))
                        .foregroundStyle(.white.opacity(0.72))
                } else {
                    Image(systemName: "person.crop.circle.badge.exclamationmark")
                        .font(.system(size: 42, weight: .medium))
                        .foregroundStyle(Color(hex: 0xB59AFF))
                    Text(Tr("未成年人模式"))
                        .font(pf(22, .semibold))
                        .foregroundStyle(.white)
                    Text(reason ?? Tr("暂时不能进入游戏"))
                        .font(pf(14.5))
                        .foregroundStyle(.white.opacity(0.68))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if remaining > 0 {
                        Text(Tr("今日剩余") + " \(remaining) " + Tr("分钟"))
                            .font(pf(12.5, .medium))
                            .foregroundStyle(.white.opacity(0.48))
                    }
                    Button(action: onClose) {
                        Text(Tr("退出游戏"))
                            .font(pf(15.5, .semibold))
                            .foregroundStyle(Color(hex: 0x151517))
                            .frame(width: 170, height: 46)
                            .background(Color.white, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 34)
        }
    }
}

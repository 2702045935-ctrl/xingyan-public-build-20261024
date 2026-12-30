import Foundation
import SwiftUI
import UIKit

extension Notification.Name {
    static let chrisFileTransferCommand = Notification.Name(
        "chris.fileTransfer.command"
    )
}

enum FileTransferPhase: String, Codable, CaseIterable {
    case queued
    case preparing
    case transferring
    case processing
    case waiting
    case paused
    case completed
    case failed
    case cancelled

    var isActive: Bool {
        switch self {
        case .queued, .preparing, .transferring, .processing, .waiting:
            return true
        case .paused, .completed, .failed, .cancelled:
            return false
        }
    }

    var isTerminal: Bool {
        switch self {
        case .completed, .failed, .cancelled:
            return true
        default:
            return false
        }
    }
}

enum FileTransferDirection: String, Codable {
    case upload
    case download
}

struct FileTransferJob: Codable, Identifiable, Equatable {
    var id: String
    var chatId: String
    var chatName: String
    var fileName: String
    var mediaKind: String
    var byteCount: Int
    var progress: Double
    var phase: FileTransferPhase
    var direction: FileTransferDirection
    var localPath: String
    var remotePath: String
    var failureReason: String?
    var bytesPerSecond: Double
    var createdAt: Date
    var updatedAt: Date
    var resumeRequested: Bool

    var fraction: Double {
        min(1, max(0, progress))
    }

    var transferredBytes: Int64 {
        Int64(max(0, Double(byteCount) * fraction))
    }

    var remainingBytes: Int64 {
        max(0, Int64(byteCount) - transferredBytes)
    }
}

final class FileTransferBadgeModel: ObservableObject {
    @Published private(set) var activeCount = 0

    fileprivate func update(_ value: Int) {
        let next = max(0, value)
        guard next != activeCount else { return }
        activeCount = next
    }
}

/// One persistent queue for every outgoing or incoming file transfer. The
/// uploader in ChatDetailView remains the network owner; this center is the
/// single source of truth for global progress, pause/resume/cancel commands,
/// completion history and restart recovery.
final class FileTransferCenter: ObservableObject {
    static let shared = FileTransferCenter()

    @Published private(set) var jobs: [FileTransferJob] = []
    let badge = FileTransferBadgeModel()

    private final class PersistCancellation {
        private let lock = NSLock()
        private var cancelled = false

        func cancel() {
            lock.lock()
            cancelled = true
            lock.unlock()
        }

        var isCancelled: Bool {
            lock.lock()
            defer { lock.unlock() }
            return cancelled
        }
    }

    private let persistenceQueue = DispatchQueue(
        label: "com.xingyan.file-transfer-center.persistence",
        qos: .utility
    )
    private let storeURL: URL = {
        let fm = FileManager.default
        let base = fm.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        )[0].appendingPathComponent(
            "FileTransferCenter",
            isDirectory: true
        )
        try? fm.createDirectory(
            at: base,
            withIntermediateDirectories: true
        )
        return base.appendingPathComponent("jobs.json")
    }()
    private var samples: [String: (date: Date, progress: Double)] = [:]
    private var resumeFallbackTasks: [String: Task<Void, Never>] = [:]
    private var lastPublishedBucket: [String: Int] = [:]
    private var lastProgressPublishAt: [String: TimeInterval] = [:]
    private var pendingPersist: (
        work: DispatchWorkItem,
        cancellation: PersistCancellation
    )?

    private init() {
        load()
        refreshBadge()
    }

    func job(_ id: String) -> FileTransferJob? {
        jobs.first { $0.id == id }
    }

    func register(
        id: String,
        chatId: String,
        chatName: String,
        fileName: String,
        mediaKind: String,
        byteCount: Int,
        localPath: String,
        remotePath: String = "",
        direction: FileTransferDirection = .upload,
        phase: FileTransferPhase = .preparing
    ) {
        guard !id.isEmpty, !chatId.isEmpty else { return }
        let now = Date()
        if let index = jobs.firstIndex(where: { $0.id == id }) {
            jobs[index].chatId = chatId
            if !chatName.isEmpty { jobs[index].chatName = chatName }
            if !fileName.isEmpty { jobs[index].fileName = fileName }
            if !mediaKind.isEmpty { jobs[index].mediaKind = mediaKind }
            if byteCount > 0 { jobs[index].byteCount = byteCount }
            if !localPath.isEmpty { jobs[index].localPath = localPath }
            if !remotePath.isEmpty { jobs[index].remotePath = remotePath }
            jobs[index].direction = direction
            if !jobs[index].phase.isTerminal && jobs[index].phase != .paused {
                jobs[index].phase = phase
            }
            jobs[index].updatedAt = now
        } else {
            let job = FileTransferJob(
                id: id,
                chatId: chatId,
                chatName: chatName.isEmpty ? Tr("会话") : chatName,
                fileName: fileName.isEmpty ? Tr("文件") : fileName,
                mediaKind: mediaKind,
                byteCount: max(0, byteCount),
                progress: phase == .queued ? 0 : 0.02,
                phase: phase,
                direction: direction,
                localPath: localPath,
                remotePath: remotePath,
                failureReason: nil,
                bytesPerSecond: 0,
                createdAt: now,
                updatedAt: now,
                resumeRequested: false
            )
            jobs.insert(job, at: 0)
            trimHistoryIfNeeded()
        }
        refreshBadge()
        persist()
    }

    func begin(_ id: String) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else {
            return
        }
        guard jobs[index].phase != .cancelled else { return }
        jobs[index].phase = .preparing
        jobs[index].progress = 0.02
        jobs[index].failureReason = nil
        jobs[index].bytesPerSecond = 0
        jobs[index].resumeRequested = false
        jobs[index].updatedAt = Date()
        samples[id] = (Date(), 0.02)
        lastPublishedBucket[id] = 2
        lastProgressPublishAt[id] = Date().timeIntervalSince1970
        resumeFallbackTasks.removeValue(forKey: id)?.cancel()
        persist()
    }

    @discardableResult
    func updateProgress(_ id: String, value: Double) -> Bool {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else {
            return false
        }
        let phase = jobs[index].phase
        guard phase != .paused,
              phase != .cancelled,
              phase != .completed,
              phase != .failed else { return false }

        let now = Date()
        let normalized = FileUploadUX.progress(value)
        let bucket = Int((normalized * 100).rounded(.down))
        if lastPublishedBucket[id] == bucket {
            return false
        }
        if normalized < 0.97,
           let lastAt = lastProgressPublishAt[id],
           now.timeIntervalSince1970 - lastAt < 0.08 {
            return false
        }
        lastPublishedBucket[id] = bucket
        lastProgressPublishAt[id] = now.timeIntervalSince1970
        if let previous = samples[id],
           normalized > previous.progress {
            let elapsed = now.timeIntervalSince(previous.date)
            if elapsed >= 0.06, jobs[index].byteCount > 0 {
                let delta = Double(jobs[index].byteCount)
                    * (normalized - previous.progress)
                let instant = delta / elapsed
                let current = jobs[index].bytesPerSecond
                jobs[index].bytesPerSecond = current > 0
                    ? current * 0.68 + instant * 0.32
                    : instant
                samples[id] = (now, normalized)
            }
        } else {
            samples[id] = (now, normalized)
        }

        jobs[index].progress = max(
            jobs[index].progress,
            normalized
        )
        jobs[index].phase = normalized >= 0.97
            ? .processing
            : .transferring
        jobs[index].failureReason = nil
        jobs[index].updatedAt = now
        schedulePersist()
        return true
    }

    func markWaiting(_ id: String) {
        guard let index = jobs.firstIndex(where: { $0.id == id }),
              jobs[index].phase != .paused,
              jobs[index].phase != .cancelled else { return }
        jobs[index].phase = .waiting
        jobs[index].progress = max(0.97, jobs[index].progress)
        jobs[index].bytesPerSecond = 0
        jobs[index].updatedAt = Date()
        schedulePersist()
    }

    func complete(_ id: String) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else {
            return
        }
        guard jobs[index].phase != .cancelled else { return }
        jobs[index].phase = .completed
        jobs[index].progress = 1
        jobs[index].bytesPerSecond = 0
        jobs[index].failureReason = nil
        jobs[index].resumeRequested = false
        jobs[index].updatedAt = Date()
        samples.removeValue(forKey: id)
        lastProgressPublishAt.removeValue(forKey: id)
        resumeFallbackTasks.removeValue(forKey: id)?.cancel()
        refreshBadge()
        persist()
    }

    func fail(_ id: String, reason: String) {
        guard let index = jobs.firstIndex(where: { $0.id == id }),
              jobs[index].phase != .paused,
              jobs[index].phase != .cancelled,
              jobs[index].phase != .completed else { return }
        jobs[index].phase = .failed
        jobs[index].failureReason = FileUploadUX.failure(reason)
        jobs[index].bytesPerSecond = 0
        jobs[index].updatedAt = Date()
        samples.removeValue(forKey: id)
        lastProgressPublishAt.removeValue(forKey: id)
        refreshBadge()
        persist()
    }

    func pause(_ id: String) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else {
            return
        }
        guard jobs[index].phase == .queued
                || jobs[index].phase.isActive else { return }
        resumeFallbackTasks.removeValue(forKey: id)?.cancel()
        jobs[index].phase = .paused
        jobs[index].bytesPerSecond = 0
        jobs[index].resumeRequested = false
        jobs[index].updatedAt = Date()
        samples.removeValue(forKey: id)
        postCommand("pause", id: id)
        refreshBadge()
        persist()
    }

    func requestResume(_ id: String) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else {
            return
        }
        guard jobs[index].phase == .paused
                || jobs[index].phase == .failed
                || jobs[index].phase == .queued else { return }
        jobs[index].phase = .queued
        jobs[index].failureReason = nil
        jobs[index].bytesPerSecond = 0
        jobs[index].resumeRequested = true
        jobs[index].progress = 0
        jobs[index].updatedAt = Date()
        samples.removeValue(forKey: id)
        postCommand("resume", id: id)
        refreshBadge()
        persist()

        resumeFallbackTasks.removeValue(forKey: id)?.cancel()
        let chatId = jobs[index].chatId
        resumeFallbackTasks[id] = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 240_000_000)
            guard !Task.isCancelled,
                  let current = self.job(id),
                  current.resumeRequested,
                  !current.chatId.isEmpty else { return }
            NotificationCenter.default.post(
                name: .chrisOpenChat,
                object: nil,
                userInfo: ["chatId": chatId]
            )
        }
    }

    func cancel(_ id: String) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else {
            return
        }
        guard !jobs[index].phase.isTerminal else { return }
        resumeFallbackTasks.removeValue(forKey: id)?.cancel()
        jobs[index].phase = .cancelled
        jobs[index].progress = 0
        jobs[index].bytesPerSecond = 0
        jobs[index].failureReason = nil
        jobs[index].resumeRequested = false
        jobs[index].updatedAt = Date()
        samples.removeValue(forKey: id)
        postCommand("cancel", id: id)
        refreshBadge()
        persist()
    }

    func remove(_ id: String) {
        guard let job = job(id), !job.phase.isActive else { return }
        jobs.removeAll { $0.id == id }
        samples.removeValue(forKey: id)
        lastPublishedBucket.removeValue(forKey: id)
        lastProgressPublishAt.removeValue(forKey: id)
        refreshBadge()
        persist()
    }

    func clearFinished() {
        jobs.removeAll { $0.phase.isTerminal }
        refreshBadge()
        persist()
    }

    func acknowledgeResume(_ id: String) {
        guard let index = jobs.firstIndex(where: { $0.id == id }),
              jobs[index].resumeRequested else { return }
        jobs[index].resumeRequested = false
        resumeFallbackTasks.removeValue(forKey: id)?.cancel()
        refreshBadge()
        persist()
    }

    func takePendingResumeIDs(for chatId: String) -> [String] {
        let ids = jobs
            .filter { $0.chatId == chatId && $0.resumeRequested }
            .map(\.id)
        guard !ids.isEmpty else { return [] }
        for id in ids {
            if let index = jobs.firstIndex(where: { $0.id == id }) {
                jobs[index].resumeRequested = false
            }
            resumeFallbackTasks.removeValue(forKey: id)?.cancel()
        }
        refreshBadge()
        persist()
        return ids
    }

    func heldIDs() -> Set<String> {
        Set(jobs.filter {
            $0.phase == .paused || $0.phase == .cancelled
        }.map(\.id))
    }

    func shouldHold(_ id: String) -> Bool {
        guard let phase = job(id)?.phase else { return false }
        return phase == .paused || phase == .cancelled
    }

    func isCancelled(_ id: String) -> Bool {
        job(id)?.phase == .cancelled
    }

    private func postCommand(_ action: String, id: String) {
        NotificationCenter.default.post(
            name: .chrisFileTransferCommand,
            object: nil,
            userInfo: ["jobId": id, "action": action]
        )
    }

    private func refreshBadge() {
        badge.update(jobs.filter {
            $0.phase.isActive || $0.phase == .paused
        }.count)
    }

    private func schedulePersist() {
        pendingPersist?.cancellation.cancel()
        pendingPersist?.work.cancel()
        let snapshot = jobs
        let url = storeURL
        let cancellation = PersistCancellation()
        let work = DispatchWorkItem {
            guard !cancellation.isCancelled else { return }
            Self.write(snapshot, to: url)
        }
        pendingPersist = (work, cancellation)
        persistenceQueue.asyncAfter(
            deadline: .now() + 0.42,
            execute: work
        )
    }

    private func persist() {
        pendingPersist?.cancellation.cancel()
        pendingPersist?.work.cancel()
        pendingPersist = nil
        let snapshot = jobs
        let url = storeURL
        persistenceQueue.async {
            Self.write(snapshot, to: url)
        }
    }

    private static func write(_ jobs: [FileTransferJob], to url: URL) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        guard let data = try? encoder.encode(jobs) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private func load() {
        guard let data = try? Data(contentsOf: storeURL) else {
            jobs = []
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        guard let decoded = try? decoder.decode(
            [FileTransferJob].self,
            from: data
        ) else {
            jobs = []
            return
        }
        let fm = FileManager.default
        var recovered = decoded
        for index in recovered.indices {
            if recovered[index].phase.isActive
                || recovered[index].phase == .queued {
                recovered[index].phase = .paused
                recovered[index].failureReason = Tr("上次传输已暂停，点继续恢复")
                recovered[index].bytesPerSecond = 0
                recovered[index].resumeRequested = false
            }
            if recovered[index].phase != .completed,
               recovered[index].phase != .cancelled,
               !recovered[index].localPath.isEmpty,
               !fm.fileExists(atPath: recovered[index].localPath) {
                recovered[index].phase = .failed
                recovered[index].failureReason = Tr("本地文件已失效")
                recovered[index].bytesPerSecond = 0
                recovered[index].resumeRequested = false
            }
        }
        jobs = recovered.sorted { $0.updatedAt > $1.updatedAt }
    }

    private func trimHistoryIfNeeded() {
        let limit = 200
        guard jobs.count > limit else { return }
        let active = jobs.filter { $0.phase.isActive || $0.phase == .paused }
        let history = jobs.filter { !$0.phase.isActive && $0.phase != .paused }
            .sorted { $0.updatedAt > $1.updatedAt }
        jobs = active + Array(history.prefix(max(0, limit - active.count)))
    }
}

struct FileTransferCenterView: View {
    @Environment(\.colorScheme) private var scheme
    @ObservedObject var center: FileTransferCenter
    let onClose: () -> Void
    let onOpenChat: (String) -> Void

    private enum Filter: String, CaseIterable, Identifiable {
        case active
        case all
        case finished

        var id: String { rawValue }

        var title: String {
            switch self {
            case .active: return Tr("进行中")
            case .all: return Tr("全部")
            case .finished: return Tr("已完成")
            }
        }
    }

    private struct TransferGroup: Identifiable {
        let id: String
        let title: String
        let jobs: [FileTransferJob]
    }

    @State private var filter: Filter = .active
    @State private var appeared = false

    var body: some View {
        NavigationStack {
            ZStack {
                C.pageBg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        overviewCard
                            .padding(.top, 8)

                        Picker("", selection: $filter) {
                            ForEach(Filter.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)

                        if visibleGroups.isEmpty {
                            emptyState
                        } else {
                            ForEach(visibleGroups) { group in
                                transferSection(group)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 34)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 8)
            }
            .navigationTitle(Tr("文件传输中心"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: onClose) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .accessibilityLabel(Tr("关闭"))
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            center.clearFinished()
                        } label: {
                            Label(Tr("清空已完成"), systemImage: "trash")
                        }
                        .disabled(!center.jobs.contains {
                            $0.phase.isTerminal
                        })
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 17, weight: .medium))
                    }
                    .accessibilityLabel(Tr("更多操作"))
                }
            }
        }
        .onAppear {
            withAnimation(
                reduceMotion
                    ? nil
                    : .interactiveSpring(
                        response: 0.46,
                        dampingFraction: 0.86
                    )
            ) {
                appeared = true
            }
        }
    }

    private var reduceMotion: Bool {
        UIAccessibility.isReduceMotionEnabled
    }

    private var activeJobs: [FileTransferJob] {
        center.jobs.filter { $0.phase.isActive || $0.phase == .paused }
    }

    private var overviewProgress: Double {
        let bytes = activeJobs.reduce(0) { $0 + $1.byteCount }
        guard bytes > 0 else {
            return activeJobs.isEmpty ? 0 : 1
        }
        let transferred = activeJobs.reduce(0.0) {
            $0 + Double($1.byteCount) * $1.fraction
        }
        return min(1, max(0, transferred / Double(bytes)))
    }

    private var overviewCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: 0x5DB8FF),
                                Color(hex: 0x3178E8)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 48, height: 48)
                    .shadow(
                        color: Color(hex: 0x3178E8).opacity(0.26),
                        radius: 9,
                        y: 4
                    )
                Image(systemName: activeJobs.isEmpty
                      ? "checkmark"
                      : "arrow.up.arrow.down")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(overviewTitle)
                    .font(systemTextFont(
                        17,
                        .semibold,
                        relativeTo: .headline
                    ))
                    .foregroundStyle(C.label)
                Text(overviewSubtitle)
                    .font(systemTextFont(
                        15,
                        .regular,
                        relativeTo: .subheadline
                    ))
                    .foregroundStyle(C.subLabel)
                    .lineLimit(1)
                if !activeJobs.isEmpty {
                    FileUploadProgressBar(
                        progress: overviewProgress,
                        tint: Color(hex: 0x347CEC),
                        height: 4
                    )
                    .padding(.top, 2)
                }
            }
            Spacer(minLength: 4)
        }
        .padding(16)
        .background(
            C.cardBg,
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(C.hairline.opacity(0.62), lineWidth: 0.6)
        }
    }

    private var overviewTitle: String {
        if activeJobs.contains(where: { $0.phase.isActive }) {
            let count = activeJobs.filter { $0.phase.isActive }.count
            return Tr("正在传输") + " \(count) " + Tr("项")
        }
        if activeJobs.contains(where: { $0.phase == .paused }) {
            return Tr("有传输等待继续")
        }
        return Tr("传输队列空闲")
    }

    private var overviewSubtitle: String {
        if activeJobs.isEmpty {
            return Tr("文件、图片和视频会统一显示在这里")
        }
        let speed = activeJobs.reduce(0) { $0 + $1.bytesPerSecond }
        let totalBytes = activeJobs.reduce(0) { $0 + $1.byteCount }
        let done = activeJobs.reduce(0.0) {
            $0 + Double($1.byteCount) * $1.fraction
        }
        if speed > 1 {
            return byteText(Int64(max(0, Double(totalBytes) - done)))
                + " · " + speedText(speed)
        }
        return byteText(Int64(totalBytes)) + " · " + Tr("等待继续或上传")
    }

    private var visibleGroups: [TransferGroup] {
        let filtered: [FileTransferJob]
        switch filter {
        case .active:
            filtered = center.jobs.filter {
                $0.phase.isActive || $0.phase == .paused
            }
        case .finished:
            filtered = center.jobs.filter {
                $0.phase == .completed
                    || $0.phase == .failed
                    || $0.phase == .cancelled
            }
        case .all:
            filtered = center.jobs
        }
        let groups: [(FileTransferPhase, String)] = [
            (.transferring, Tr("正在传输")),
            (.preparing, Tr("正在准备")),
            (.processing, Tr("正在确认")),
            (.waiting, Tr("等待网络")),
            (.queued, Tr("等待传输")),
            (.paused, Tr("已暂停")),
            (.failed, Tr("需要处理")),
            (.completed, Tr("已完成")),
            (.cancelled, Tr("已取消"))
        ]
        return groups.compactMap { phase, title in
            let rows = filtered.filter { $0.phase == phase }
            return rows.isEmpty
                ? nil
                : TransferGroup(id: phase.rawValue, title: title, jobs: rows)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "arrow.up.arrow.down.circle")
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(C.subLabel.opacity(0.66))
            Text(filter == .active ? Tr("没有正在传输的文件") : Tr("暂无记录"))
                .font(systemTextFont(
                    17,
                    .semibold,
                    relativeTo: .headline
                ))
                .foregroundStyle(C.label)
            Text(Tr("在聊天里发送文件、图片或视频后会进入全局队列"))
                .font(systemTextFont(
                    15,
                    .regular,
                    relativeTo: .subheadline
                ))
                .foregroundStyle(C.subLabel)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 56)
    }

    private func transferSection(
        _ group: TransferGroup
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(group.title)
                    .font(systemTextFont(
                        13,
                        .semibold,
                        relativeTo: .footnote
                    ))
                    .foregroundStyle(C.subLabel)
                Spacer()
                Text("\(group.jobs.count)")
                    .font(systemTextFont(
                        13,
                        .medium,
                        relativeTo: .footnote
                    ))
                    .monospacedDigit()
                    .foregroundStyle(C.subLabel.opacity(0.72))
            }
            .padding(.horizontal, 4)

            VStack(spacing: 0) {
                ForEach(Array(group.jobs.enumerated()), id: \.element.id) {
                    index, job in
                    transferRow(job)
                    if index < group.jobs.count - 1 {
                        Rectangle()
                            .fill(C.hairline.opacity(0.62))
                            .frame(height: 0.5)
                            .padding(.leading, 76)
                    }
                }
            }
            .background(
                C.cardBg,
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(C.hairline.opacity(0.62), lineWidth: 0.6)
            }
        }
    }

    private func transferRow(_ job: FileTransferJob) -> some View {
        let look = FileKind.look(job.fileName)
        return HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(look.color.opacity(scheme == .dark ? 0.16 : 0.10))
                VStack(spacing: 1) {
                    Image(systemName: look.symbol)
                        .font(.system(size: 18, weight: .medium))
                    Text(look.badge)
                        .font(pfExact(6.8, .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.58)
                }
                .foregroundStyle(look.color)
            }
            .frame(width: 48, height: 52)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(job.fileName)
                        .font(systemTextFont(
                            17,
                            .semibold,
                            relativeTo: .headline
                        ))
                        .foregroundStyle(C.label)
                        .lineLimit(2)
                        .truncationMode(.middle)
                    Spacer(minLength: 4)
                    Text(statusLabel(job.phase))
                        .font(systemTextFont(
                            13,
                            .medium,
                            relativeTo: .footnote
                        ))
                        .foregroundStyle(statusColor(job.phase))
                        .monospacedDigit()
                }

                Text(
                    (job.direction == .upload ? Tr("发送给") : Tr("来自"))
                        + " " + job.chatName
                )
                .font(systemTextFont(
                    15,
                    .regular,
                    relativeTo: .subheadline
                ))
                .foregroundStyle(C.subLabel)
                .lineLimit(1)

                if job.phase.isActive || job.phase == .paused
                    || job.phase == .failed {
                    FileUploadProgressBar(
                        progress: job.phase == .failed ? 1 : job.fraction,
                        tint: statusColor(job.phase),
                        height: 3
                    )
                    .padding(.top, 2)
                }

                HStack(spacing: 6) {
                    Text(byteText(job.phase == .completed
                                  ? Int64(job.byteCount)
                                  : job.transferredBytes))
                    if job.byteCount > 0 {
                        Text("/")
                        Text(byteText(Int64(job.byteCount)))
                    }
                    if job.phase.isActive && job.bytesPerSecond > 1 {
                        Text("·")
                        Text(speedText(job.bytesPerSecond))
                        if let eta = etaText(job) {
                            Text("·")
                            Text(eta)
                        }
                    }
                }
                .font(systemTextFont(
                    13,
                    .regular,
                    relativeTo: .footnote
                ))
                .monospacedDigit()
                .foregroundStyle(C.subLabel.opacity(0.88))
                .lineLimit(1)

                if let reason = job.failureReason, !reason.isEmpty {
                    Text(reason)
                        .font(systemTextFont(
                            13,
                            .regular,
                            relativeTo: .footnote
                        ))
                        .foregroundStyle(C.red)
                        .lineLimit(2)
                }
            }

            rowMenu(job)
                .padding(.top, -4)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
    }

    private func rowMenu(_ job: FileTransferJob) -> some View {
        Menu {
            if job.phase.isActive {
                Button {
                    UISelectionFeedbackGenerator().selectionChanged()
                    center.pause(job.id)
                } label: {
                    Label(Tr("暂停"), systemImage: "pause.fill")
                }
            }
            if job.phase == .paused || job.phase == .failed {
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    center.requestResume(job.id)
                    center.acknowledgeResume(job.id)
                    onOpenChat(job.chatId)
                } label: {
                    Label(
                        job.phase == .failed ? Tr("重试") : Tr("继续"),
                        systemImage: "arrow.clockwise"
                    )
                }
            }
            Button {
                onOpenChat(job.chatId)
            } label: {
                Label(Tr("打开会话"), systemImage: "bubble.left")
            }
            if job.phase.isActive || job.phase == .queued {
                Divider()
                Button(role: .destructive) {
                    center.cancel(job.id)
                } label: {
                    Label(Tr("取消传输"), systemImage: "xmark.circle")
                }
            }
            if job.phase.isTerminal {
                Divider()
                Button(role: .destructive) {
                    center.remove(job.id)
                } label: {
                    Label(Tr("移除记录"), systemImage: "trash")
                }
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(C.subLabel)
                .frame(width: 34, height: 34)
                .background(
                    Circle().fill(C.fieldBg.opacity(scheme == .dark ? 0.72 : 0.9))
                )
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Tr("传输操作"))
    }

    private func statusLabel(_ phase: FileTransferPhase) -> String {
        switch phase {
        case .queued: return Tr("等待")
        case .preparing: return Tr("准备")
        case .transferring: return Tr("上传中")
        case .processing: return Tr("确认中")
        case .waiting: return Tr("等待网络")
        case .paused: return Tr("已暂停")
        case .completed: return Tr("已完成")
        case .failed: return Tr("失败")
        case .cancelled: return Tr("已取消")
        }
    }

    private func statusColor(_ phase: FileTransferPhase) -> Color {
        switch phase {
        case .completed: return C.green
        case .failed: return C.red
        case .paused, .waiting: return Color(hex: 0xF0A12B)
        case .cancelled: return C.subLabel
        default: return Color(hex: 0x347CEC)
        }
    }

    private func byteText(_ bytes: Int64) -> String {
        ByteCountFormatter.string(
            fromByteCount: max(0, bytes),
            countStyle: .file
        )
    }

    private func speedText(_ bytesPerSecond: Double) -> String {
        byteText(Int64(bytesPerSecond)) + "/s"
    }

    private func etaText(_ job: FileTransferJob) -> String? {
        guard job.bytesPerSecond > 1,
              job.remainingBytes > 0 else { return nil }
        let seconds = Int(
            ceil(Double(job.remainingBytes) / job.bytesPerSecond)
        )
        if seconds < 60 { return "\(max(1, seconds))" + Tr("秒") }
        return "\(max(1, (seconds + 59) / 60))" + Tr("分钟")
    }
}

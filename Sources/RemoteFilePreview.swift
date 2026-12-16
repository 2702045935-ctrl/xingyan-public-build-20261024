import Foundation
import SwiftUI
import UIKit

struct RemoteFilePreviewData: Identifiable {
    let id = UUID()
    var name: String
    var path: String
    var bytes: Int = 0
    var favoriteTitle: String = ""
    var favoriteFrom: String = ""
}

@MainActor
final class RemoteFilePreviewModel: ObservableObject {
    enum Phase: Equatable {
        case idle
        case downloading
        case ready(URL)
        case failed(String)
    }

    @Published private(set) var phase: Phase
    @Published private(set) var progress: Double = 0
    @Published private(set) var receivedBytes: Int64 = 0
    @Published private(set) var expectedBytes: Int64
    @Published var downloadEnabled: Bool

    let item: RemoteFilePreviewData

    private var task: Task<Void, Never>?
    private var activeRun = UUID()
    private static let preferenceKey = "xingyan.filePreview.downloadEnabled"

    init(item: RemoteFilePreviewData) {
        self.item = item
        expectedBytes = Int64(max(0, item.bytes))
        let preferred = MyFilesPickerView.previewName(
            item.name,
            path: item.path
        )
        if let local = RemoteFileCache.localFile(
            path: item.path,
            preferredName: preferred
        ) {
            phase = .ready(local.local)
            progress = 1
            if let size = Self.fileSize(local.local) {
                receivedBytes = size
                expectedBytes = size
            }
            downloadEnabled = true
        } else {
            phase = .idle
            let stored = UserDefaults.standard.object(
                forKey: Self.preferenceKey
            ) as? Bool
            downloadEnabled = stored ?? true
        }
    }

    func prepare() {
        guard case .idle = phase, downloadEnabled else { return }
        startDownload()
    }

    func setDownloadEnabled(_ enabled: Bool) {
        downloadEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: Self.preferenceKey)
        if enabled {
            switch phase {
            case .idle, .failed:
                startDownload()
            default:
                break
            }
        } else {
            cancelDownload()
        }
    }

    func startDownload() {
        if case .downloading = phase { return }
        if case .ready = phase { return }
        guard !item.path.isEmpty else {
            downloadEnabled = false
            phase = .failed(Tr("这个文件找不到了"))
            return
        }

        let run = UUID()
        activeRun = run
        progress = 0
        receivedBytes = 0
        phase = .downloading
        let preferred = MyFilesPickerView.previewName(
            item.name,
            path: item.path
        )
        task = Task { [weak self] in
            do {
                let file = try await RemoteFileCache.shared.downloadForPreview(
                    path: item.path,
                    preferredName: preferred
                ) { [weak self] fraction, received, expected in
                    Task { @MainActor [weak self] in
                        guard let self, self.activeRun == run else { return }
                        self.receivedBytes = max(0, received)
                        if expected > 0 {
                            self.expectedBytes = expected
                        }
                        let total = expected > 0
                            ? expected
                            : self.expectedBytes
                        if received > 0, total > 0 {
                            self.progress = FileUploadUX.progress(
                                Double(received) / Double(total)
                            )
                        } else {
                            self.progress = FileUploadUX.progress(fraction)
                        }
                    }
                }
                guard let self,
                      self.activeRun == run,
                      !Task.isCancelled else { return }
                self.task = nil
                self.progress = 1
                if let size = Self.fileSize(file.local) {
                    self.receivedBytes = size
                    self.expectedBytes = size
                }
                self.phase = .ready(file.local)
            } catch is CancellationError {
                self?.resetAfterCancel(run: run)
            } catch let error as URLError where error.code == .cancelled {
                self?.resetAfterCancel(run: run)
            } catch {
                guard let self, self.activeRun == run else { return }
                self.task = nil
                self.downloadEnabled = false
                self.phase = .failed(
                    (error as? APIError)?.errorDescription
                        ?? Tr("文件下载失败，检查一下网络")
                )
            }
        }
    }

    func cancelDownload() {
        activeRun = UUID()
        task?.cancel()
        task = nil
        guard case .downloading = phase else { return }
        progress = 0
        receivedBytes = 0
        phase = .idle
    }

    private func resetAfterCancel(run: UUID) {
        guard activeRun == run else { return }
        task = nil
        progress = 0
        receivedBytes = 0
        phase = .idle
    }

    private static func fileSize(_ url: URL) -> Int64? {
        guard let value = try? url.resourceValues(
            forKeys: [.fileSizeKey]
        ).fileSize else { return nil }
        return Int64(value)
    }
}

@MainActor
struct RemoteFilePreviewSheet: View {
    @Environment(\.dismiss) private var dismiss

    let item: RemoteFilePreviewData
    @StateObject private var model: RemoteFilePreviewModel

    init(item: RemoteFilePreviewData) {
        self.item = item
        _model = StateObject(
            wrappedValue: RemoteFilePreviewModel(item: item)
        )
    }

    private var displayName: String {
        var value = item.name
            .replacingOccurrences(
                of: "xingyan-upload-[0-9A-Fa-f-]{36}-",
                with: "",
                options: .regularExpression
            )
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty { value = Tr("文件") }
        return value
    }

    var body: some View {
        Group {
            if case .ready(let local) = model.phase {
                FilePreviewSheet(
                    name: displayName,
                    local: local,
                    favoriteTitle: item.favoriteTitle,
                    favoriteFrom: item.favoriteFrom
                )
            } else {
                downloadPage
            }
        }
        .task { model.prepare() }
    }

    private var downloadPage: some View {
        NavigationStack {
            ZStack {
                C.pageBg.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        fileHero
                        transferCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 22)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle(displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Text(Tr("完成"))
                            .font(pf(15, .semibold))
                            .foregroundStyle(C.label)
                    }
                    .buttonStyle(XDesignPressStyle())
                    .accessibilityLabel(Tr("关闭"))
                }
            }
        }
    }

    private var fileHero: some View {
        let look = FileKind.look(displayName)
        return VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(look.color.opacity(0.12))
                Image(systemName: look.symbol)
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundStyle(look.color)
                Text(look.badge.uppercased())
                    .font(pfExact(9, .bold))
                    .foregroundStyle(look.color)
                    .padding(.horizontal, 7)
                    .frame(height: 18)
                    .background(
                        look.color.opacity(0.13),
                        in: Capsule()
                    )
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity,
                        alignment: .bottomTrailing
                    )
                    .padding(8)
            }
            .frame(width: 96, height: 96)
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(look.color.opacity(0.18), lineWidth: 0.7)
            }

            Text(displayName)
                .font(pf(20, .semibold))
                .foregroundStyle(C.label)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .truncationMode(.middle)

            HStack(spacing: 7) {
                Text(fileSizeText)
                if !item.favoriteFrom.isEmpty {
                    Text("·")
                    Text(item.favoriteFrom)
                        .lineLimit(1)
                }
            }
            .font(pf(12.5))
            .foregroundStyle(C.subLabel)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 18)
        .padding(.vertical, 24)
        .background(
            C.cardBg,
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.6)
        }
    }

    private var transferCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(statusTitle)
                        .font(pf(15.5, .semibold))
                        .foregroundStyle(C.label)
                    Text(statusDetail)
                        .font(pf(12.5))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(2)
                }
                Spacer(minLength: 8)
                if model.phase == .downloading,
                   model.expectedBytes > 0 {
                    Text("\(Int(model.progress * 100))%")
                        .font(pf(13, .semibold))
                        .foregroundStyle(C.green)
                        .monospacedDigit()
                }
            }

            if model.phase == .downloading,
               model.expectedBytes <= 0 {
                ProgressView()
                    .progressViewStyle(.linear)
                    .tint(C.green)
            } else {
                FileUploadProgressBar(
                    progress: model.phase == .downloading
                        ? model.progress
                        : 0,
                    tint: progressTint,
                    height: 5
                )
            }

            if case .failed(let message) = model.phase {
                Text(message)
                    .font(pf(12.5))
                    .foregroundStyle(C.red)
                    .lineLimit(3)
            }

            Divider()
                .overlay(C.hairline.opacity(0.62))

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Tr("下载原文件"))
                        .font(pf(15))
                        .foregroundStyle(C.label)
                    Text(downloadHint)
                        .font(pf(12))
                        .foregroundStyle(C.subLabel)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Toggle(
                    Tr("下载原文件"),
                    isOn: Binding(
                        get: { model.downloadEnabled },
                        set: { model.setDownloadEnabled($0) }
                    )
                )
                .labelsHidden()
                .tint(C.green)
            }
        }
        .padding(16)
        .background(
            C.cardBg,
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(C.hairline.opacity(0.72), lineWidth: 0.6)
        }
    }

    private var statusTitle: String {
        switch model.phase {
        case .idle:
            return model.downloadEnabled
                ? Tr("正在准备文件")
                : Tr("下载原文件")
        case .downloading:
            return Tr("正在下载原文件")
        case .failed:
            return Tr("下载失败")
        case .ready:
            return Tr("已下载")
        }
    }

    private var statusDetail: String {
        switch model.phase {
        case .downloading:
            let received = ByteCountFormatter.string(
                fromByteCount: model.receivedBytes,
                countStyle: .file
            )
            if model.expectedBytes > 0 {
                let total = ByteCountFormatter.string(
                    fromByteCount: model.expectedBytes,
                    countStyle: .file
                )
                return received + " / " + total
            }
            return received
        case .idle:
            return Tr("下载完成后在本机预览")
        case .failed:
            return fileSizeText
        case .ready:
            return Tr("本地文件")
        }
    }

    private var downloadHint: String {
        if model.downloadEnabled {
            return Tr("关闭后会停止本次下载")
        }
        return Tr("开启后在本机预览")
    }

    private var progressTint: Color {
        if case .failed = model.phase { return C.red }
        return C.green
    }

    private var fileSizeText: String {
        let bytes = model.expectedBytes > 0
            ? model.expectedBytes
            : Int64(max(0, item.bytes))
        guard bytes > 0 else { return Tr("文件") }
        return ByteCountFormatter.string(
            fromByteCount: bytes,
            countStyle: .file
        )
    }
}

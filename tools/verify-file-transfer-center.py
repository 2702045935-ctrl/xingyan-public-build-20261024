#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CENTER = (ROOT / "Sources" / "FileTransferCenter.swift").read_text(
    encoding="utf-8"
)
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
SIDEBAR = (ROOT / "Sources" / "AccountSidebarView.swift").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("file transfer center verification failed: " + message)


require(
    "final class FileTransferCenter: ObservableObject" in CENTER
    and "final class FileTransferBadgeModel: ObservableObject" in CENTER
    and "let badge = FileTransferBadgeModel()" in CENTER
    and "enum FileTransferPhase: String, Codable" in CENTER
    and "case queued" in CENTER
    and "case paused" in CENTER
    and "case cancelled" in CENTER
    and "var resumeRequested: Bool" in CENTER
    and "func register(" in CENTER
    and "func begin(" in CENTER
    and "func updateProgress(" in CENTER
    and "func pause(" in CENTER
    and "func requestResume(" in CENTER
    and "func cancel(" in CENTER
    and "func complete(" in CENTER
    and "func fail(" in CENTER
    and "bytesPerSecond" in CENTER
    and "remainingBytes" in CENTER
    and "etaText(" in CENTER
    and "jobs.json" in CENTER
    and "Atomic" not in CENTER
    and ".atomic" in CENTER
    and "private func load()" in CENTER
    and "recovered[index].phase = .paused" in CENTER
    and "lastProgressPublishAt" in CENTER
    and "now.timeIntervalSince1970 - lastAt < 0.08" in CENTER
    and "persistenceQueue.asyncAfter(" in CENTER
    and "deadline: .now() + 0.42" in CENTER,
    "the system transfer service must persist a complete state machine "
    "with restart recovery, speed and ETA",
)
require(
    "struct FileTransferCenterView: View" in CENTER
    and "overviewCard" in CENTER
    and "Picker(\"\", selection: $filter)" in CENTER
    and "transferSection(" in CENTER
    and "transferRow(" in CENTER
    and "rowMenu(" in CENTER
    and "center.pause(job.id)" in CENTER
    and "center.requestResume(job.id)" in CENTER
    and "center.cancel(job.id)" in CENTER
    and "FileUploadProgressBar(" in CENTER
    and "tint: FileTransferVisual.highlightBlue" in CENTER
    and "tint: statusColor(job.phase)" not in CENTER
    and "onOpenChat(job.chatId)" in CENTER,
    "the transfer center UI must expose global progress, sections and "
    "per-job pause/resume/cancel/open actions with highlight-blue bars",
)
require(
    "@State private var pendingTransferTasks: [String: Task<Void, Never>]" in CHAT
    and "private func registerTransferJob(" in CHAT
    and "private func reconcileFileTransferOutbox()" in CHAT
    and "private func handleFileTransferCommand(" in CHAT
    and "private func resumePendingTransfer(" in CHAT
    and "private func cancelPendingTransfer(" in CHAT
    and ".onReceive(\n            NotificationCenter.default.publisher(for: .chrisFileTransferCommand)" in CHAT
    and "!FileTransferCenter.shared.shouldHold($0.id)" in CHAT
    and "center.complete(pending.id)" in CHAT
    and "center.fail(pending.id, reason: reason)" in CHAT,
    "chat uploads must feed the same global queue and honor pause, resume "
    "and cancel commands without changing the upload transport",
)
require(
    "@ObservedObject private var transferBadge = FileTransferCenter.shared.badge"
    in SIDEBAR
    and "transferBadge.activeCount" in SIDEBAR
    and "fileTransfers.jobs" not in SIDEBAR
    and 'title: Tr("文件传输中心")' in SIDEBAR
    and 'symbol: "arrow.up.arrow.down.circle"' in SIDEBAR
    and "@State private var showTransfers = false" in SIDEBAR
    and "FileTransferCenterView(" in SIDEBAR,
    "the account sidebar must provide the single global transfer center "
    "entry with an active job badge",
)

print("file-transfer-center: passed")

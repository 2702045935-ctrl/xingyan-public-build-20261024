#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
DISCOVER = (ROOT / "Sources" / "DiscoverView.swift").read_text(
    encoding="utf-8"
)
CELL = (ROOT / "Sources" / "NativeMomentRowCell.swift").read_text(
    encoding="utf-8"
)
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment local-first verification failed: " + message)


require(
    "if let cached = NativeMomentImageStore.shared.memoryCached(" in CELL
    and "image = cached\n            placeholder.isHidden = true" in CELL
    and "pendingPath = \"\"\n            return" in CELL
    and "func prime(path: String, image: UIImage, maxSide: CGFloat = 1440)" in CELL,
    "moment images must paint a cached local frame before changing the remote path",
)
require(
    "stageLocalImagePreview(\n                cover,\n                prefix: \"local-moment-\\(id)-cover\"" in DISCOVER
    and "let localVideoPath = optimistic.video ?? \"\"" in DISCOVER
    and "let localVideoCover = optimistic.videoCover ?? \"\"" in DISCOVER
    and "confirmed.video = localVideoPath" in DISCOVER
    and "confirmed.videoCover = localVideoCover" in DISCOVER,
    "newly published videos must keep their local file and cover while the "
    "confirmed card replaces the optimistic card",
)
require(
    "private func stageLocalMomentVideo(_ source: URL) async -> URL" in DISCOVER
    and "LocalStore.stageOutboxFile(" in DISCOVER
    and 'name: "local-moment-\\(UUID().uuidString).\\(ext)"' in DISCOVER
    and "pickedVideo = localURL" in DISCOVER
    and "private static func videoURL(for rawPath: String) -> URL?" in CELL
    and "MomentVideoResolver.url(for: rawPath)" in CELL
    and "enum MomentVideoResolver" in CORE
    and "URL(fileURLWithPath: path)" in CORE,
    "videos copied to local storage must resolve directly to file URLs and "
    "play immediately",
)
require(
    "func persist(path: String, data: Data, maxSide: CGFloat = 1440)" in CELL
    and "ImageStore.shared.diskRead(rawKey)" in CELL
    and "let localURL: URL? = {" in CELL
    and "if let url = URL(string: normalized), url.isFileURL" in CELL
    and "await ImageStore.shared.loadImage(" in CELL
    and "NativeMomentImageStore.shared.persist(\n                            path: r.url" in DISCOVER
    and "NativeMomentImageStore.shared.persist(\n                                path: cp" in DISCOVER,
    "published image and video-cover paths must stay available from local disk "
    "after the optimistic card is replaced",
)
require(
    "private func isPendingLocalMoment" in DISCOVER
    and 'moment.id.hasPrefix("local-moment-")' in DISCOVER
    and 'Tr("正在发布，完成后即可操作")' in DISCOVER
    and "guard !isPendingLocalMoment(moment) else" in DISCOVER,
    "pending local moments must never reach server-only actions",
)
require(
    "python3 tools/verify-moment-local-first.py" in WORKFLOW,
    "moment local-first rendering regression must stay in the iOS gate",
)

print("moment-local-first: passed")

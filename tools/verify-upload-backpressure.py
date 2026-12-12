#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("upload backpressure verification failed: " + message)


require(
    "let maxParallel = 4" in CHAT
    and "while next < min(maxParallel, total)" in CHAT
    and "while next < min(6, total)" not in CHAT,
    "multi-image uploads must stay below the owner-shard media limit",
)
require(
    "Task.sleep(nanoseconds: delays[attempt])" not in API,
    "upload admission control must queue on the server, not retry at the client",
)
require(
    "let progress = min(1, max(0," in API
    and "let progress = min(0.97" not in API,
    "transport progress must report completed file transfer instead of "
    "freezing at the old 87-percent mapping",
)
require(
    'static let mediaUploadBase = "https://43.242.194.89:8443"' in API
    and '"https://u.598218.xyz:8443"' in API[
        API.index("static let directUploadBases"):
        API.index("private(set) var token", API.index("static let directUploadBases"))
    ]
    and '"u.598218.xyz"' in API[API.index("static let trustedHosts"):
                               API.index("static func trustedHost")],
    "media uploads must use the direct IP before the SNI-sensitive domain",
)
require(
    "private var uploadBases: [String] {" in API
    and "API.directUploadBases" in API[
        API.index("private var uploadBases: [String] {"):
        API.index("private func uploadFailureMessage", API.index("private var uploadBases"))
    ],
    "media uploads must not fall back through the slow public ingress",
)
require(
    'private func uploadData(' in API
    and "dataUrl: \"data:image/jpeg;base64,\"" not in API[
        API.index("func uploadAvatar("):
        API.index("func uploadOriginal(", API.index("func uploadAvatar("))
    ]
    and "dataUrl: \"data:image/jpeg;base64,\"" not in API[
        API.index("private func uploadData("):
        API.index("private func postDirectUpload", API.index("private func uploadData("))
    ],
    "avatar and media uploads must have only one raw upload path",
)
require(
    "try await API.shared.send(" in CHAT[
        CHAT.index("private func sendPendingMediaMessage"):
        CHAT.index("private func cleanupOptimisticMedia", CHAT.index("private func sendPendingMediaMessage"))
    ]
    and API.count("path: \"/api/chats/\\(chatId)/messages\"") == 2
    and API.count("controlFallback: true") == 2,
    "chat envelopes must use the routed TLS gateway with control fallback",
)
require(
    "controlFallback: Bool = false" in API
    and "if controlFallback, !candidates.contains(API.publicIngressBase)" in API,
    "raw direct uploads still need a valid control-plane fallback",
)

print("upload-backpressure: passed")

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
    API.index('"https://u.598218.xyz:8443"')
    < API.index('"https://43.242.194.89:8443"')
    and '"u.598218.xyz"' in API[API.index("static let trustedHosts"):
                               API.index("static func trustedHost")],
    "media uploads must prefer the trusted direct domain over a raw IP fallback",
)
require(
    "private var uploadBases: [String] {" in API
    and API[
        API.index("private var uploadBases: [String] {"):
        API.index("private func uploadFailureMessage", API.index("private var uploadBases"))
    ].count("API.directUploadBases") == 1
    and "result.append(base)" not in API[
        API.index("private var uploadBases: [String] {"):
        API.index("private func uploadFailureMessage", API.index("private var uploadBases"))
    ],
    "media must not fall back through the public control ingress",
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
    "try await API.shared.sendDirect(" in CHAT
    and "try await API.shared.sendDirect(" in CHAT[
        CHAT.index("private func sendPendingMediaMessage"):
        CHAT.index("private func cleanupOptimisticMedia", CHAT.index("private func sendPendingMediaMessage"))
    ]
    and "imgW: Int = 0" in API[API.index("func sendDirect"):API.index("func recall", API.index("func sendDirect"))],
    "media message commit must use the same direct data-plane origin",
)
require(
    "controlFallback: true" in API
    and "if controlFallback, !base.isEmpty, !candidates.contains(base)" in API,
    "small media envelopes need a control-plane fallback after direct failure",
)

print("upload-backpressure: passed")

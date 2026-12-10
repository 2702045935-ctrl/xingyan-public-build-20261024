#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
INFO = (ROOT / "Info.plist").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("direct TLS pin verification failed: " + message)


require(
    "SecTrustCopyCertificateChain(trust) as? [SecCertificate]" in API
    and "SecTrustGetCertificateAtIndex(trust, 0)" in API
    and "if chain.isEmpty, let leaf" in API,
    "direct-cell TLS must fall back to the leaf certificate on iOS 27",
)
require(
    'CrashCatcher.note("媒体发送", diagnostic)' in CHAT
    and "let networkError = error as NSError" in CHAT,
    "media failures must retain the real network error",
)
require(
    "<key>NSAllowsArbitraryLoads</key><true/>" in INFO,
    "iOS 27 ATS must permit the pinned direct-cell TLS session",
)

print("direct-tls-pin: passed")

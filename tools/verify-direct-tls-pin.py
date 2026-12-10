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
    and "if chain.isEmpty, let leaf" in API
    and "SecTrustSetAnchorCertificates(" in API
    and "SecTrustSetAnchorCertificatesOnly(trust, true)" in API
    and "SecTrustSetPolicies(trust, [policy] as CFArray)" in API,
    "direct-cell TLS must re-anchor and re-evaluate the pinned leaf on iOS 27",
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

#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SCANNER = (ROOT / "Sources" / "ScannerView.swift").read_text(encoding="utf-8")
SHOP = (ROOT / "Sources" / "ShopLink.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("scan service verification failed: " + message)


require(
    "private let scannedServiceBlockedSchemes: Set<String>" in SCANNER
    and '"data", "file", "http", "https", "javascript", "luchat", "xingyan"' in SCANNER
    and '#"^[a-z][a-z0-9+.-]{1,31}$"#' in SCANNER
    and "private func scannedServiceURL(_ raw: String) -> URL?" in SCANNER,
    "scanner must recognize service app deep links while blocking unsafe schemes",
)
require(
    "ExternalLinkRouter.prefersSystem(url)" in SCANNER
    and "openScannedServiceURL(url, app: app)" in SCANNER
    and "UIApplication.shared.open(url, options: [:])" in SCANNER
    and 'app.scanTextResult = url.absoluteString' in SCANNER,
    "shared-mobility links must open the owning app and preserve a safe fallback",
)
require(
    '"hellobike.com", "hellobike.cn", "haluo.com", "mobike.com"' in SHOP
    and '"didi.cn", "didiglobal.com", "limebike.com"' in SHOP
    and "xiaohongshu.com" not in SHOP
    and "douyin.com" not in SHOP
    and "if let web = URL(string: link.url)," in SHOP
    and "ExternalLinkRouter.prefersNativeCheckout(web)" in SHOP
    and "inApp(web)" in SHOP
    and "checkoutSchemes" in SHOP
    and '"/checkout", "/cashier", "/payment"' in SHOP,
    "known shared-bike web hosts must prefer their native system app",
)
require(
    ".upce, .itf14, .i2of5, .pdf417" in SCANNER
    and ".itf14, .interleaved2of5, .codabar" in SCANNER
    and "private var actionableURL: URL?" in SCANNER
    and "Text(webURL != nil ? Tr(\"浏览器打开\") : Tr(\"打开\"))" in SCANNER,
    "scanner must cover retail and logistics barcodes and only show valid result actions",
)
require(
    "presentAfterScanner {\n            app.scanTextResult = t\n        }" in SCANNER
    and "try await API.shared.addFriend(username: t)" not in SCANNER
    and "var loginCode = t" not in SCANNER,
    "unknown parking and service codes must never be auto-added as friends or login codes",
)
require(
    "python3 tools/verify-scan-service-links.py" in WORKFLOW,
    "shared-mobility scan regression must run in the iOS gate",
)

print("scan-service-links: passed")

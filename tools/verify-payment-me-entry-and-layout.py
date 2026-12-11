#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
PAY = (ROOT / "Sources" / "PaymentUI.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("payment Me entry verification failed: " + message)


require(
    'private func payItem(group: Int?)' in ME
    and 'label: "星言支付"' in ME
    and 'action: "pay"' in ME
    and '"pay": 1' in ME
    and 'case "service", "pay": return 1' in ME
    and 'case "pay": path.append("pay")' in ME
    and '} else if key == "pay" {' in ME
    and "PayOfficialView(" in ME
    and "name: payOfficialName" in ME
    and "subtitle: payOfficialSubtitle" in ME
    and "avatar: payOfficialAvatar" in ME,
    "Xingyan Pay must always be present in the Me service group and open the shared pay page",
)
require(
    ME.count('action == "pay"') >= 1
    and "!hasPay && !insertedPay" in ME
    and "out.append(payItem(group: 1))" in ME,
    "the pay entry must be deterministic and not duplicate a server-provided pay row",
)
require(
    "paymentPrimaryActions" in PAY
    and "transactionFeed(limit: 3)" in PAY
    and ".tabViewStyle(.page(indexDisplayMode: .never))" in PAY
    and ".padding(.horizontal, 16)" in PAY
    and "RoundedRectangle(cornerRadius: 18, style: .continuous)" in PAY
    and "Text(subtitle)" in PAY
    and ".font(pf(34, .bold))" in PAY,
    "the pay page must use one Apple Pay-style hierarchy without page-dot clutter",
)
require(
    "python3 tools/verify-payment-me-entry-and-layout.py" in WORKFLOW,
    "the payment entry regression must run in the iOS gate",
)

print("payment-me-entry-and-layout: passed")

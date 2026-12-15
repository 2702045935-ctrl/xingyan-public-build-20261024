#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
PAYMENT = (ROOT / "Sources" / "PaymentUI.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("payment gold card verification failed: " + message)


require(
    "struct StarPayGoldCardSurface: View" in PAYMENT
    and "struct StarPayGoldCardFace: View" in PAYMENT
    and "StarPayGoldBrushedMetal" in PAYMENT
    and ".compositingGroup()" in PAYMENT,
    "gold card must use a dedicated layered metal surface instead of a tinted black card",
)
require(
    "StarPayPhysicalCardSurface(radius: 28)" in PAYMENT
    and "showGoldCard: goldUnlocked" in PAYMENT
    and "if showGoldCard {" in PAYMENT
    and "private struct PayGoldCardDetailView" in PAYMENT
    and "private var goldCardSection" in PAYMENT,
    "normal users must keep the black card while eligible users can open a separate gold-card page",
)
require(
    "private static let goldThreshold = 50_000.0" in PAYMENT
    and "adminGoldPreview" in PAYMENT
    and "app.me?.ops == true" in PAYMENT
    and "普通用户累计消费满" in PAYMENT,
    "gold card must be admin-preview first and later unlock from cumulative spending",
)
require(
    "python3 tools/verify-payment-gold-card.py" in WORKFLOW,
    "gold card regression must run in the iOS build gate",
)

physical = PAYMENT.split(
    "struct StarPayPhysicalCardSurface", 1
)[1].split("private struct StarPayBrushedSurface", 1)[0]
gold = PAYMENT.split(
    "struct StarPayGoldCardSurface", 1
)[1].split("private struct StarPayGoldBrushedMetal", 1)[0]
balance = PAYMENT.split(
    "private var walletBalanceCard", 1
)[1].split("private var appleWalletHeader", 1)[0]
channels = PAYMENT.split(
    "private var paymentChannelsSection", 1
)[1].split("private var financeAccountCard", 1)[0]
require(
    "RadialGradient(" not in physical
    and "blendMode(.screen)" not in physical
    and ".shadow(" not in physical
    and "RadialGradient(" not in gold
    and "blendMode(.screen)" not in gold
    and ".shadow(" not in gold
    and ".blur(" not in balance
    and ".shadow(" not in balance
    and "selected.tint.opacity(0.10)" not in channels,
    "Xingyan Pay cards must keep a clean system surface without ambient glow",
)

print("payment-gold-card: passed")

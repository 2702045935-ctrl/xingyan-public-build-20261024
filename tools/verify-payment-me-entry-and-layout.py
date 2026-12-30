#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
ME = (ROOT / "Sources" / "MeView.swift").read_text(encoding="utf-8")
PAY = (ROOT / "Sources" / "PaymentUI.swift").read_text(encoding="utf-8")
PAY_CODE = (ROOT / "Sources" / "PayCode.swift").read_text(encoding="utf-8")
CARDS = (ROOT / "Sources" / "CardsView.swift").read_text(encoding="utf-8")
BILLS = (ROOT / "Sources" / "BillsView.swift").read_text(encoding="utf-8")
WALLET = (ROOT / "Sources" / "WalletMoney.swift").read_text(encoding="utf-8")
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
    and "systemTextFont(\n                    34,\n                    .bold,\n                    relativeTo: .largeTitle\n                )" in PAY,
    "the pay page must use one Apple Pay-style hierarchy without page-dot clutter",
)
require(
    "StarPayMoneyIcon(size: 29)" not in ME
    and "MeLineIcon(symbol: symbol, colors: colors)" in ME
    and 'case "pay", "paycode", "bills": return blue' in ME,
    "the Xingyan Pay entry must use the shared Apple-style filled tile icon "
    "instead of the retired glossy money object",
)
require(
    "struct PayAppleHeader<Right: View>: View" in PAY
    and "enum PayAppleLayout" in PAY
    and "static let pageInset: CGFloat = 16" in PAY
    and "static let rowHeight: CGFloat = 58" in PAY
    and "struct PayAppleCircleAction: View" in PAY
    and "PayAppleCircleAction(" in PAY_CODE
    and "PayAppleCircleAction(" in BILLS
    and 'title: Tr("收付款")' in PAY_CODE
    and 'title: Tr("二维码收款")' in PAY_CODE
    and 'title: Tr("付款")' in PAY_CODE
    and 'title: Tr("卡包")' in CARDS
    and "PayGroupCard {" in CARDS
    and 'title: Tr("账单")' in BILLS
    and 'title: Tr("充值")' in WALLET
    and 'title: Tr("零钱提现")' in WALLET,
    "all primary payment pages must share the Apple Pay header, margins and grouped-card system",
)
require(
    "enum PaymentBrand: String, CaseIterable, Identifiable" in PAY
    and "case xingyan" in PAY
    and "case alipay" in PAY
    and "case wechat" in PAY
    and "struct PaymentBrandMark: View" in PAY
    and 'Text("支")' in PAY
    and 'Image(systemName: "bubble.left.fill")' in PAY
    and "@AppStorage(\"starpay.preferredChannel.v1\")" in PAY
    and "private var paymentChannelsSection: some View" in PAY
    and "paymentChannelsSection" in PAY
    and "RadialGradient(" in PAY
    and 'Tr("实际可用方式以收银台返回为准")' in PAY,
    "the payment center must expose immersive Xingyan, Alipay and WeChat channel choices",
)
require(
    "python3 tools/verify-payment-me-entry-and-layout.py" in WORKFLOW,
    "the payment entry regression must run in the iOS gate",
)

print("payment-me-entry-and-layout: passed")

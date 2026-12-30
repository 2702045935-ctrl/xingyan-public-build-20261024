#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CARDS = (ROOT / "Sources" / "CardsView.swift").read_text(encoding="utf-8")
PAY = (ROOT / "Sources" / "PaymentUI.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
PAY_SHEET = (ROOT / "Sources" / "XingyanPay.swift").read_text(encoding="utf-8")
WALLET = (ROOT / "Sources" / "WalletMoney.swift").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("wallet layout verification failed: " + message)


require(
    "private var focusedCardID: String?" in CARDS
    and "walletCardStack(live)" in CARDS
    and "private var walletCardPeek: CGFloat { 42 }" in CARDS
    and "ZStack(alignment: .top)" in CARDS
    and "zIndex(Double(ordered.count - index))" in CARDS,
    "available wallet cards must render as an overlapping Apple Wallet-style deck",
)
require(
    "if index == 0 {\n                        open = card" in CARDS
    and "focusedCardID = card.id" in CARDS
    and "private func walletCardFace" in CARDS
    and "maskedCardCode" in CARDS,
    "tapping a back card must focus it before opening its detail",
)
require(
    "paymentPrimaryActions" in PAY
    and "PayCodePage()" in PAY
    and "ReceiveCodePage()" in PAY
    and "private struct PayPrimaryActionPressStyle" in PAY
    and "Color.dyn(0x000000, 0xFFFFFF)" in PAY
    and "Color.dyn(0xFFFFFF, 0x000000)" in PAY,
    "Star Pay home must use Apple Wallet's high-contrast compact pay action",
)
require(
    "private var appleWalletHeader" in PAY
    and "PayAppleHeader(title: name" in PAY
    and "Text(title)\n                .font(systemTextFont(\n"
        "                    34,\n"
        "                    .bold,\n"
        "                    relativeTo: .largeTitle\n"
        "                ))" in PAY
    and "Text(subtitle)" in PAY
    and 'Image(systemName: "plus")' in PAY
    and "private struct PayWalletManagementView" in PAY
    and "private func managementRow" in PAY
    and 'managementRow(Tr("卡包")' in PAY
    and "CardsView()" in PAY
    and 'managementRow(Tr("支付安全")' in PAY
    and 'managementRow(Tr("虚拟卡")' in PAY,
    "Star Pay must use a large Wallet title and a separate wallet-management page",
)
require(
    "private struct StarPayGuideView" in PAY
    and "starpay.guide.seen.v2" in PAY
    and "TabView(selection: $page)" in PAY
    and "开始使用" in PAY,
    "Star Pay must provide a first-use Wallet guide with persistent completion",
)
require(
    "wallet.deck.tip.seen.v2" in CARDS
    and "private var walletDeckTip" in CARDS
    and "deckTipSeen = true" in CARDS,
    "multi-card wallet guidance must appear once and dismiss after the first deck interaction",
)
require(
    "amountBlock\n                    cardFace\n                    applePayPaymentDetails" in PAY_SHEET
    and "private var applePayPaymentDetails" in PAY_SHEET
    and "PayDetailRow(title: Tr(\"付款方式\")" in PAY_SHEET
    and "PayDetailRow(title: Tr(\"安全验证\")" in PAY_SHEET
    and "ApplePayAuthorizationButtonStyle(enabled: !busy)" in PAY_SHEET,
    "the payment sheet must follow Apple Pay amount, card, details and authorization order",
)
require(
    "TabView(selection: $paymentPage)" in PAY
    and ".tabViewStyle(.page(indexDisplayMode: .never))" in PAY
    and 'Picker("", selection: $paymentPage)' in PAY
    and 'Text(Tr("卡片")).tag(0)' in PAY
    and 'Text(Tr("服务")).tag(1)' in PAY
    and ".pickerStyle(.segmented)" in PAY
    and "private var walletCardsPage" in PAY
    and "private var financeFunctionsPage" in PAY
    and "paymentHero" in PAY
    and "walletBalanceCard" in PAY
    and "private struct PayGoldCardDetailView" in PAY,
    "the payment center must use native paging with two cards first and functions second",
)
require(
    "private var financeFunctionsPage" in PAY
    and "private var financeAccountCard" in PAY
    and 'financeSection(Tr("快捷服务"))' in PAY
    and 'financeSection(Tr("常用服务"))' in PAY
    and 'financeSection(Tr("最近交易"))' in PAY
    and 'financeSection(Tr("安全中心"))' in PAY
    and 'financeSection(Tr("账户管理"))' in PAY
    and "LazyVGrid(" in PAY
    and "private func financeRow(" in PAY
    and "PaymentTransferPicker()" in PAY
    and 'Tr("收付款")' in PAY
    and 'Tr("扫一扫")' in PAY
    and 'Tr("转账")' in PAY
    and 'Tr("卡包")' in PAY
    and 'Tr("充值")' in PAY
    and 'Tr("提现")' in PAY
    and 'Tr("账单")' in PAY
    and 'Tr("支付安全")' in PAY
    and 'Tr("虚拟卡")' in PAY
    and 'Tr("支付密码")' in PAY
    and 'Tr("支付分")' in PAY
    and "ForEach(Array(entries.enumerated())" in PAY
    and "selectedLedger = entry" in PAY
    and "private func paymentServiceLabel(" not in PAY,
    "the second payment page must use the bank-style account overview, shortcut grid and grouped service cards",
)
require(
    "private var payOfficialConversationPreview" in CHATS
    and "Text(payOfficialConversationPreview)" in CHATS
    and "entry.reason" in CHATS
    and 'sign + "¥" + moneyFmt(abs(entry.delta))' in CHATS
    and "API.shared.ledgerBills(limit: 1)" in CHATS
    and 'event.type == "transfer" || event.type == "balance"' in CHATS,
    "the Star Pay conversation preview must refresh with the latest transaction reason, time and amount",
)
require(
    "requestId: String = UUID().uuidString" in API
    and "pendingRequestId" in WALLET
    and "requestId: pendingRequestId" in WALLET
    and "rechargeRequestId" in (ROOT / "Sources" / "Profile.swift").read_text(encoding="utf-8"),
    "wallet operations must retain one idempotency key across request retries",
)
require(
    "python3 tools/verify-wallet-layout.py" in WORKFLOW,
    "wallet layout regression must run in the iOS gate",
)

print("wallet-layout: passed")

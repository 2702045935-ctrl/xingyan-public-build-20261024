from pathlib import Path


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(message)


source = Path("Sources/PaymentUI.swift").read_text(encoding="utf-8")
start = source.index("private var financeFunctionsPage")
end = source.index("private var walletBalanceCard", start)
page = source[start:end]

require("ScrollView(showsIndicators: false)" in page, "Star Pay service page must be native scrolling")
require("List {" not in page, "Star Pay service page must not fall back to a settings list")
require("financeOverviewCard" in page, "Star Pay service page needs an account overview")
require("financeShortcutGrid" in page, "Star Pay service page needs bank-style quick actions")
require("financeSectionTitle" in page, "Star Pay service page needs grouped service hierarchy")
require("financeTransactionRow" in page, "Star Pay service page needs a bank-style recent activity card")

for destination in (
    "PayCodePage()",
    "CardsView()",
    "RechargeView()",
    "WithdrawView()",
    "BillsView()",
    "AccountSecurityView()",
    "VirtualCardView()",
    "PayPasswordView()",
    "PayScoreView()",
):
    require(destination in page, f"Star Pay service destination missing: {destination}")

require("showTransferPicker = true" in page, "Transfer action is missing")
require("showScanner = true" in page, "Scanner action is missing")
require("PayWalletManagementView(" in page, "Wallet management destination is missing")

print("star-pay-bank-home: passed")

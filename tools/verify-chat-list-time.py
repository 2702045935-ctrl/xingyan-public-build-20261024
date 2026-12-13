#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CORE = (ROOT / "Sources" / "Core.swift").read_text(encoding="utf-8")
CHATS = (ROOT / "Sources" / "ChatsView.swift").read_text(encoding="utf-8")
NATIVE = (ROOT / "Sources" / "NativeChatRowCell.swift").read_text(
    encoding="utf-8"
)
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("chat list time verification failed: " + message)


require(
    "static func listConversation(_ s: String?) -> String" in CORE
    and "private static func conversationPeriod(for date: Date)" in CORE
    and 'case 6..<9: return "早上"' in CORE
    and 'case 12..<13: return "中午"' in CORE
    and "if age < 3600" in CORE
    and 'return "\\(max(1, Int(age / 60)))分钟前"' in CORE
    and 'return "昨天 " + clock'
    in CORE[
        CORE.index("static func listConversation"):
        CORE.index("private static func conversationPeriod")
    ]
    and 'if days == 2 { return "前天 " + clock }'
    in CORE[
        CORE.index("static func listConversation"):
        CORE.index("private static func conversationPeriod")
    ]
    and "+ \" \" + fConversationClock.string(from: d)"
    in CORE[
        CORE.index("static func listConversation"):
        CORE.index("private static func conversationPeriod")
    ]
    and 'if Lang.code != "zh" { return listApple(s) }' in CORE
    and 'formatter(template: "MMMd", fallback: "M月d日")' in CORE
    and 'formatter(template: "yMMMd", fallback: "yyyy年M月d日")' in CORE
    and 'formatter(template: "EEEE", fallback: "EEEE")' in CORE,
    "conversation time must cover just-now, yesterday, two days, "
    "this week, this year and previous years",
)
require(
    CHATS.count("TimeFmt.listConversation(") >= 3
    and "TimeFmt.listApple(chat.listTimestamp)" not in CHATS
    and CHATS.count(".fixedSize(horizontal: true, vertical: false)") >= 2
    and ".minimumScaleFactor(0.78)" not in CHATS[
        CHATS.index("Text(TimeFmt.listConversation(chat.listTimestamp))"):
        CHATS.index("private var mentionPreview",
                    CHATS.index("Text(TimeFmt.listConversation(chat.listTimestamp))"))
    ],
    "all conversation-list time surfaces must use the same formatter",
)
require(
    "static func measuredTimeWidth(_ text: String, font: UIFont?)" in NATIVE
    and "ceil(measured) + 2" in NATIVE
    and "timeMinWidthConstraint?.constant = NativeChatRowMetrics.measuredTimeWidth("
    in NATIVE
    and "timeLabel.adjustsFontSizeToFitWidth = false" in NATIVE
    and "timeLabel.setContentCompressionResistancePriority(.required, for: .horizontal)"
    in NATIVE
    and "static let timeRailWidth" not in NATIVE,
    "the conversation time rail must reserve the measured text width instead "
    "of clipping long localised dates behind a fixed 52-point column",
)
require(
    "python3 tools/verify-chat-list-time.py" in WORKFLOW,
    "conversation-time regression must run in the iOS gate",
)

print("chat-list-time: passed")

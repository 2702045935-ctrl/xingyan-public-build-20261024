#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "SupportView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
CASE = (ROOT / "server" / "lib" / "support-case.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("support team system verification failed: " + message)


require(
    "private var quickAccessGrid: some View" in VIEW
    and "SupportDiagnosisSheet" in VIEW
    and "Section(Tr(\"团队通道\"))" in VIEW
    and "Section(Tr(\"知识库\"))" in VIEW
    and "queuePosition" in VIEW
    and "slaDueAt" in VIEW,
    "the redesigned support home must combine diagnosis, team routing, "
    "knowledge and live queue state",
)
require(
    "private var supportHero: some View" in VIEW
    and "private func heroMetric(" in VIEW
    and "private func quickAccessWide(" in VIEW
    and "AppSemanticColor.highlight.opacity(0.11)" in VIEW
    and "C.cardBg,\n                in: RoundedRectangle(cornerRadius: 16, style: .continuous)" in VIEW
    and "LinearGradient(" not in VIEW.split("private var supportHero", 1)[1].split(
        "private func heroMetric", 1
    )[0]
    and "0x123B4C" not in VIEW
    and "0x2BD6C2" not in VIEW,
    "the support team home must use Apple Support-style grouped surfaces, "
    "one semantic accent, restrained status hierarchy and calm utility tiles "
    "instead of a promotional gradient hero",
)
require(
    "stageDot(Tr(\"提交\")" in VIEW
    and "stageDot(Tr(\"自助\")" in VIEW
    and "stageDot(Tr(\"人工\")" in VIEW
    and "stageDot(Tr(\"完成\")" in VIEW
    and 'perform("reply")' in VIEW
    and 'perform("human")' in VIEW
    and 'perform("resolve")' in VIEW
    and 'perform("reopen")' in VIEW,
    "ticket detail must expose the complete self-service, human and closure "
    "state machine",
)
require(
    "var priority: String?" in API
    and "var teamId: String?" in API
    and "var slaDueAt: String?" in API
    and "var updates: [SupportUpdate]?" in API
    and "func supportTicketAction(" in API,
    "the client contract must carry team, SLA, timeline and user actions",
)
require(
    "createSupportCase(" in SERVER
    and "normalizeSupportCase(" in SERVER
    and "addSupportUpdate(" in SERVER
    and "parts[2] && method === 'POST'" in SERVER
    and "SUPPORT_TEAMS" in SERVER
    and "findKnowledgeAnswer" in CASE
    and "priorityFor" in CASE
    and "slaMinutesFor" in CASE,
    "the server must implement triage, durable timeline, queue and support "
    "case transitions",
)
require(
    "node server/test/support-case.test.js" in WORKFLOW
    and "python3 tools/verify-support-team-system.py" in WORKFLOW,
    "the system support state machine must run in the iOS gate",
)

print("support-team-system: passed")

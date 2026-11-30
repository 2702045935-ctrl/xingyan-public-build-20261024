#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VIEW = (ROOT / "Sources" / "DiscoverView.swift").read_text(encoding="utf-8")
API = (ROOT / "Sources" / "API.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
WORKFLOW = (ROOT / ".github" / "workflows" / "build-ios.yml").read_text(
    encoding="utf-8"
)


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("moment AI/location verification failed: " + message)


require(
    'Text(aiWriting' in VIEW
    and 'Tr("AI 帮写")' in VIEW
    and 'Tr("AI 润色")' in VIEW
    and "private func writeMomentDraft()" in VIEW
    and "aiPreviousDraft = draft" in VIEW
    and 'Text(Tr("撤销"))' in VIEW
    and "localMomentDraft(" in VIEW
    and 'Tr("已生成可编辑草稿")' in VIEW,
    "the composer must expose a compact AI draft/polish action with undo",
)
require(
    "func writeMoment(draft: String" in API
    and '"/api/ai/moment-assist"' in API
    and '"imageCount": imageCount' in API
    and '"hasVideo": hasVideo' in API
    and '"location": location' in API,
    "the app must send draft and media/place context to the owned AI endpoint",
)
require(
    "parts[0] === 'ai' && parts[1] === 'moment-assist'" in SERVER
    and "只生成一段可编辑文字，不发布" in SERVER
    and "await llmChat(" in SERVER
    and "apiKey: cfg.apiKey || 'local-ai-fallback'" in SERVER
    and "'http://127.0.0.1:15790'" in SERVER
    and "ok(res, { text })" in SERVER
    and "postMoment(" not in SERVER[
        SERVER.index("parts[0] === 'ai' && parts[1] === 'moment-assist'"):
        SERVER.index("/* 红包详情", SERVER.index("parts[0] === 'ai' && parts[1] === 'moment-assist'"))
    ],
    "AI writing must return editable text only and must never publish on its own",
)
require(
    "private struct PlaceChoice: Identifiable, Equatable" in VIEW
    and "private func loadPlaces() async" in VIEW
    and 'placeSectionTitle(Tr("当前定位"))' in VIEW
    and '? Tr("附近地点")' in VIEW
    and 'Tr("搜索结果")' in VIEW
    and "API.shared.geoSearch(q: query" in VIEW
    and "MKLocalSearch(request: request)" in VIEW
    and "distanceText(distance)" in VIEW
    and "text = place.name" in VIEW,
    "place selection must provide current location, nearby/search results, addresses and distances",
)
require(
    "python3 tools/verify-moment-ai-location.py" in WORKFLOW,
    "the AI writer and nearby-place regression must run in the iOS gate",
)

print("moment-ai-location: passed")

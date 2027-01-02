#!/usr/bin/env python3
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHAT = (ROOT / "Sources" / "ChatDetailView.swift").read_text(encoding="utf-8")
CALL = (ROOT / "Sources" / "CallView.swift").read_text(encoding="utf-8")
CALL_CENTER = (ROOT / "Sources" / "CallCenter.swift").read_text(encoding="utf-8")
MAIN_TAB = (ROOT / "Sources" / "MainTab.swift").read_text(encoding="utf-8")
SERVER = (ROOT / "server" / "server.js").read_text(encoding="utf-8")
LOCATION = (ROOT / "Sources" / "LiveLocation.swift").read_text(encoding="utf-8")
BOTTOM = (ROOT / "Sources" / "BottomSheetSystem.swift").read_text(encoding="utf-8")


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit("location/call polish verification failed: " + message)


require(
    "WhatsAppMessageTicks" not in CHAT
    and "tickCount" not in CHAT,
    "conversation bubbles must not draw delivery checkmarks",
)
require(
    all(token in CHAT for token in (
        "你已取消",
        "对方已取消",
        "未接通",
        "未接听",
        "对方忙线",
        "对方不在线",
        "通话时长 ",
        "phone.arrow.up.right.fill",
    )),
    "call records must distinguish cancelled, missed, rejected, busy, offline and completed states",
)
require(
    "struct CallRecordBubble" in CHAT
    and "RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius" in CHAT
    and ".fill(C.cardBg)" in CHAT
    and "ChatMessageSurface.cardBorder" in CHAT
    and "OrbitTheme.jade" in CHAT,
    "call records must use the unified premium call card",
)
require(
    "struct SendLocationView" in LOCATION
    and "RoundedRectangle(cornerRadius: 26" in LOCATION
    and "LinearGradient(" in LOCATION
    and "GlassBackground" not in LOCATION,
    "send-location must use the production map surface instead of the old glass stack",
)
require(
    "MapAnnotation(coordinate:" in LOCATION
    and "private var floatingHeader" in LOCATION
    and "private var floatingPanel" in LOCATION
    and "NativeMediaGlassSurface(" in LOCATION
    and "private var participantStack" in LOCATION
    and "每 5 秒自动更新" in LOCATION
    and "停止共享" in LOCATION,
    "live location must use a quiet map canvas, native glass chrome, "
    "avatar annotations and compact participant controls",
)
require(
    "liveSessionId: String? = nil" in (
        ROOT / "Sources" / "LocationView.swift"
    ).read_text(encoding="utf-8")
    and "sendLiveLocationCard(sessionId:" in CHAT
    and '"liveSessionId": sessionId' in CHAT
    and "joiningSessionId: sessionId" in CHAT
    and "var joiningSessionId: String? = nil" in LOCATION
    and "let existing = await API.shared.liveState(" in LOCATION
    and "共享已结束" in LOCATION
    and "if !r.joined {\n                onStarted?(r.sessionId, lat, lng)" in LOCATION,
    "a live-location invite card must carry its session and join without creating a new room",
)
require(
    "struct BottomChoiceSheet: View" in BOTTOM
    and "struct BottomChoiceItem: Identifiable" in BOTTOM
    and "BottomChoiceSheet(" in CHAT
    and ".height(BottomChoiceSheet.preferredHeight(itemCount: 2))" in CHAT
    and ".presentationDetents([.fraction(0.72), .large])" in CHAT
    and ".presentationDetents([.fraction(0.78), .large])" in CHAT
    and ".presentationDetents([.fraction(0.86), .large])" in CHAT
    and ".animation(.spring(response: 0.28, dampingFraction: 0.90),\n                                   value: voiceMode)"
    in CHAT,
    "location choices and secondary location sheets must rise from the bottom like WeChat, with the voice composer using the same motion",
)
require(
    "width: ChatMessageSurface.cardWidth" in CHAT
    and "height: 150" in CHAT
    and "mappin.and.ellipse" in CHAT
    and ".background(bubbleFill)" in CHAT
    and ".frame(width: ChatMessageSurface.cardWidth)" in CHAT
    and "RoundedRectangle(cornerRadius: ChatMessageSurface.cardRadius" in CHAT
    and "MapSnapshotView(point: pt, width: 216, height: 136)" not in CHAT
    and "BubbleFill(mine: false, tail: showTail)" not in CHAT,
    "sent map cards must use the unified premium map media card",
)
require(
    "private var avatarLayer" in CALL
    and "size: 96," in CALL
    and "radius: 48," in CALL
    and "circle: true" in CALL
    and "statusText" in CALL
    and "bottomBar" in CALL
    and "LinearGradient(" in CALL,
    "voice-call must use the FaceTime-style circular identity and system controls",
)
require(
    MAIN_TAB.count(".overlay(CallOverlay())") >= 6
    and "ScannedWebBrowserView(url: url)" in MAIN_TAB
    and "ScannedTextResultView(text: text)" in MAIN_TAB
    and "DDDetailView(" in MAIN_TAB
    and "product: product" in MAIN_TAB
    and "DeferredChatView(chat: chat).environmentObject(app)" in MAIN_TAB
    and "GameWebPage(game: game).environmentObject(app)" in MAIN_TAB,
    "an active voice call must stay above every app full-screen presentation",
)
require(
    "private var callSurface" in CALL
    and "NavigationStack" not in CALL
    and ".transition(.opacity)" in CALL
    and ".animation(.easeInOut(duration: 0.2), value: call.phase)" in CALL
    and ".animation(.easeInOut(duration: 0.2), value: call.isVideo)" in CALL
    and "withAnimation(.easeInOut(duration: 0.2))" in CALL_CENTER
    and "isVideo.toggle()" in CALL_CENTER,
    "voice and video must stay in one persistent call surface without page jumps",
)
require(
    "const duplicate = calls.get(callId);" in SERVER
    and "duplicateInvite: true" in SERVER
    and "通话邀请没有送达，请检查网络后重试" in CALL_CENTER
    and "let ready = await Realtime.shared.waitUntilReady(timeout: 6)" in CALL_CENTER
    and "guard ready else" in CALL_CENTER,
    "duplicate call invites must be idempotent and failed signalling must terminate visibly",
)
require(
    'sendCall(["action": "accept"])' in CALL_CENTER
    and "phase = .connecting\n                tip = \"正在接通…\"" in CALL_CENTER
    and "callSend(user.id, Object.assign({}, accepted, { peerId: peer, echoed: true }))" in SERVER
    and "[call.from, call.to].forEach((id) => callSend(id" in SERVER,
    "accepted calls must be acknowledged to both sides before showing active",
)
require(
    "const CALL_STATE_RANK = { ringing: 0, accepting: 1, active: 2, ended: 3 }" in SERVER
    and "function callTransition(call, next, reason)" in SERVER
    and "callTransition(call, 'accepting', 'accept');" in SERVER
    and "function markCallMediaReady(call, userId, kind)" in SERVER
    and "callTransition(call, 'active', 'media-ready')" in SERVER
    and "action === 'media-ready'" in SERVER
    and "callTransition(call, 'ended', reason);" in SERVER,
    "one-to-one calls must activate only after both media sides are ready",
)
require(
    "sendMediaReady(\"audio\")" in CALL_CENTER
    and 'self.sendMediaReady("video")' in CALL_CENTER
    and 'case "active":' in CALL_CENTER,
    "the client must report media readiness and wait for server active",
)
require(
    "function callSessionPorts(userId)" in SERVER
    and "syncCallSession(user.id, socket, 'register')" in SERVER
    and "syncCallSession(user.id, socket, 'heartbeat')" in SERVER
    and "syncCallSession(user.id, socket, 'unregister')" in SERVER
    and "'/__shard/call-session'" in SERVER
    and "const targetPort =" not in SERVER,
    "call signaling must target live device session leases instead of a guessed shard",
)
require(
    "private var callModeText" in CALL
    and "private var callBottomFalloff" in CALL
    and "private var videoPlaceholder" in CALL
    and "private var dockMicKey" in CALL
    and "private var dockSpeakerKey" in CALL
    and "private var dockHangupKey" in CALL
    and "private var dockCameraKey" in CALL
    and "private var dockFlipKey" in CALL
    and "callSecondaryPill(" in CALL
    and "private enum CallControlRole" in CALL
    and "private struct CallControlCircleBackground" in CALL
    and "private struct CallControlCapsuleBackground" in CALL
    and "private struct CallControlPressStyle" in CALL
    and "CallControlCircleBackground(" in CALL
    and "CallControlCapsuleBackground(" in CALL
    and "CallControlPressStyle(" in CALL
    and "frame(width: 56, height: 56)" in CALL
    and "frame(width: 72, height: 72)" in CALL
    and "veilStrength: role.veilStrength" in CALL
    and ".interactiveSpring(" in CALL
    and "topPill(" not in CALL
    and "RoundedRectangle(cornerRadius: 22, style: .continuous)" in CALL,
    "voice and video must share one iOS 27 immersive call language with "
    "real glass circle/capsule controls, restrained role colors, spring press "
    "feedback, a mode label, readable falloffs and a rounded PiP",
)
require(
    "private var groupLayer" in CALL
    and "private func groupRoomHeader(" in CALL
    and "private func groupVoiceStage(" in CALL
    and "private func groupVideoStage(" in CALL
    and "private func groupSeatGrid(" in CALL
    and "private func groupSeat(" in CALL
    and "private func groupEmptySeat(" in CALL
    and "private var groupRoomControls" in CALL
    and "private var dockInviteKey" in CALL
    and "ForEach(0..<9, id: \\.self)" in CALL
    and 'Text("\\(call.roster.count)/9 " + Tr("人在房内"))' in CALL
    and 'Text(Tr("空麦位"))' in CALL
    and '"person.badge.plus"' in CALL
    and "call.isGroupCall && call.phase == .active" in CALL
    and "private struct GroupVoiceRoomBackdrop: View" in CALL
    and "private struct GroupVoiceLiveBars: View" in CALL
    and "private struct GroupVoiceBubbleSurface: View" in CALL
    and CALL.count("NativeMediaGlassSurface(") >= 6
    and "TimelineView(" in CALL[
        CALL.index("private func groupSeatGrid"):
        CALL.index("private func groupSeat(")
    ]
    and "floatX: CGFloat" in CALL
    and "floatY: CGFloat" in CALL
    and "GroupVoiceBubbleSurface(" in CALL
    and "GroupVoiceRoomBackdrop(" in CALL
    and "GroupVoiceLiveBars(" in CALL
    and "private func startGroupVideoCapture()" in CALL_CENTER
    and "startGroupVideoCapture()" in CALL_CENTER
    and "自研群视频 SFU 正在接入" not in CALL_CENTER
    and "self.localVideo = track" in CALL_CENTER
    and "track.isEnabled = !self.cameraOff" in CALL_CENTER
    and "if isGroupCall,\n           !cameraOff,\n           localVideoTrack == nil" in CALL_CENTER
    and "VideoSurface(track: videoTrack)" in CALL
    and "cornerRadius: 30," in CALL
    and "groupRoomControls" in CALL,
    "group voice and group video must use a real iOS 27 glass room with a "
    "featured stage, nine individually floating glass member bubbles, "
    "voice-reactive swelling, live waveform bars, tappable floating empty "
    "seats and room controls",
)
require(
    "private func islandBody(width: CGFloat, height: CGFloat)" in CALL
    and "@State private var islandExpanded = false" in CALL
    and "let fullWidth = min(\n                call.isVideo ? 332 : 288" in CALL
    and "let compactWidth = min(" in CALL
    and "private func compactIslandBody(" in CALL
    and "private func expandedIslandBody(" in CALL
    and "islandExpanded = true" in CALL
    and "@State private var islandOrigin: CGPoint? = nil" in CALL
    and "DragGesture(minimumDistance: 10)" in CALL
    and "x: x + w / 2" in CALL
    and "islandOrigin = CGPoint(x: nextX, y: nextY)" in CALL
    and "private func islandArtwork(size: CGFloat)" in CALL
    and "private func islandControl(" in CALL
    and "MiniCallWaveform()" in CALL
    and "Color.black,\n            in: RoundedRectangle(cornerRadius: height / 2"
    in CALL
    and "Color(hex: 0x30D158)" in CALL
    and "Color(hex: 0xFA5151)" in CALL
    and "call.restore()" in CALL
    and ".scale(scale: 0.86, anchor: .top)" in CALL
    and "value: call.minimized" in CALL,
    "minimized voice and video calls must enter a compact Apple-style Dynamic "
    "Island, spring-expand into a draggable PiP capsule with live waveform, "
    "video thumbnail, timer, mute, hangup, 44pt targets and restore motion",
)

print("location-call-polish: passed")

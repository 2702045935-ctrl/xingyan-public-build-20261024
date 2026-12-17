import Foundation
import SwiftUI
import Network

struct PushEvent: Equatable {
    var type = ""
    var action = ""
    var userId = ""
    var nickname = ""
    var chatId = ""
    var messageId = ""
    var seq = 0
    var deliveredSeq = 0
    var readSeq = 0
    var cleared = false
    var clearedSeq = 0
    var hidden: Bool? = nil
    var chat: Chat? = nil
    var message: Message? = nil
    var fromId = ""
    var balance: Double? = nil
    var announce = ""
    var user: User? = nil
    var relationshipEdge: RelationshipEdge? = nil

    var momentUnread: Int? = nil
    var momentUnreadDelta: Int? = nil
    var momentId = ""

    var momentNoticeUnread: Int? = nil

    var burnIds: [String] = []

    var momentNotice: MomentNotice? = nil
    var momentNoticeItems: [MomentNotice]? = nil

    var callLevels: [String: Double] = [:]

    var friendRequests: Int? = nil

    var transferFromId = ""
    var transferStatus = ""
    var transferAmount: Double? = nil
    var callId = ""
    var callAction = ""
    var callMedia = ""
    var callPeerId = ""
    var callOwnerId = ""
    var callPeerName = ""
    var callPeerAvatar = ""
    var callError = ""

    var callPeerMuted = false
    var callPeerCameraOff = false
    var callPeerVideo = false

    var callRoomId = ""
    var callChatId = ""
    var callRoster: [GroupCallMember] = []

    var callSDP: String? = nil
    var callSDPType: String? = nil

    var callAudioData: String? = nil

    var callCandidate: String? = nil

    var callReason = ""

    var pairCode = ""
    var pairDevice = ""

    var callSameNetwork = false

    var roomId = ""
    var liveAction = ""
    var liveText = ""
    var liveFrom = ""
    var watching = 0
    var likes = 0

    var liveFromId = ""
    var liveSigKind = ""
    var liveSDP = ""
    var liveCandidate = ""

    var patFrom = ""
    var patTo = ""
    var tick = 0

    var callActive: Bool? = nil
}

final class RxClock: @unchecked Sendable {
    private let lock = NSLock()
    private var t = Date()
    func touch() { lock.lock(); t = Date(); lock.unlock() }
    var value: Date { lock.lock(); defer { lock.unlock() }; return t }
}

enum RealtimePhase: Equatable {
    case signedOut
    case connecting(attempt: Int)
    case socketOpen
    case ready
    case recovering(attempt: Int, retryAfter: TimeInterval)
    case requiresLogin
}

@MainActor
final class Realtime: ObservableObject {
    static let shared = Realtime()

    @Published private(set) var event = PushEvent()
    @Published private(set) var phase: RealtimePhase = .signedOut
    @Published private(set) var networkAvailable = true

    var connected: Bool {
        switch phase {
        case .socketOpen, .ready: return true
        default: return false
        }
    }

    var ready: Bool {
        if case .ready = phase { return true }
        return false
    }

    private var socket: URLSessionWebSocketTask?
    private var socketSession: URLSession?
    private var socketToken = ""
    private var socketGeneration = 0
    private var loop: Task<Void, Never>?
    private var tick = 0

    private var plainFallback = false
    private static let directFallbackHost = "43.242.194.89:8443"
    /* The trusted public ingress points at the active dual-cell generation.
       A direct origin is only a recovery path after that ingress fails, so a
       fresh login cannot spend its first frame deadline on an older cell. */
    private var preferDirectTransport = false
    private var directTransportFailures = 0

    static func isLanHost(_ host: String) -> Bool {
        let h = (host.split(separator: ":").first.map(String.init) ?? host).lowercased()
        if h == "localhost" || h == "127.0.0.1" || h == "::1" { return true }
        if h.hasPrefix("10.") || h.hasPrefix("192.168.") { return true }
        if h.hasPrefix("172.") {
            let second = Int(h.split(separator: ".").dropFirst().first.map(String.init) ?? "") ?? 0
            return second >= 16 && second <= 31
        }
        return false
    }
    private var failCount = 0
    private let pathMonitor = NWPathMonitor()
    private let pathQueue = DispatchQueue(label: "com.chris.chatnative.realtime.path")
    private var pathMonitorStarted = false
    private var pathSatisfied = true
    private var lastPathKind = ""

    private var socketUpAt = Date()

    private var pending: PushEvent?
    private var publishTask: Task<Void, Never>?
    private var chatEventHandler: ((PushEvent) -> Void)?
    private var detailChatId = ""
    private var detailChatEventHandler: ((PushEvent) -> Void)?

    private var heartbeat: Task<Void, Never>?
    private let rxClock = RxClock()

    private var ackPending: [String: Int] = [:]
    private var ackTask: Task<Void, Never>?

    /// 会话摘要不能走 `@Published event` 的单槽合并：高频群消息会在 SwiftUI
    /// 合并刷新前覆盖中间事件。这里逐条同步交给 AppState，其他页面仍继续
    /// 使用公开的 event 流。
    func setChatEventHandler(_ handler: ((PushEvent) -> Void)?) {
        chatEventHandler = handler
    }

    func setChatDetailEventHandler(chatId: String,
                                   handler: @escaping (PushEvent) -> Void) {
        detailChatId = chatId
        detailChatEventHandler = handler
    }

    func clearChatDetailEventHandler(chatId: String) {
        guard detailChatId == chatId else { return }
        detailChatId = ""
        detailChatEventHandler = nil
    }

    static func isChatStateEvent(_ type: String) -> Bool {
        switch type {
        case "message", "chat", "read", "receipt", "sync", "recall", "ready":
            return true
        default:
            return false
        }
    }

    func ackDelivery(chatId: String, seq: Int) {
        guard !chatId.isEmpty, seq > 0 else { return }
        if let cur = ackPending[chatId], cur >= seq { return }
        ackPending[chatId] = seq
        if ackTask != nil { return }
        ackTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard let self = self else { return }
            self.flushAcks()
            self.ackTask = nil
        }
    }

    private func flushAcks() {
        let batch = ackPending
        ackPending.removeAll()
        for (chatId, seq) in batch {
            sendJSON(["type": "ack", "chatId": chatId, "seq": seq])
        }
    }

    func start() {
        ensurePathMonitor()

        let currentToken = API.shared.token
        if socket != nil, socketToken == currentToken {
            let age = Date().timeIntervalSince(socketUpAt)
            if ready || age < 12 { return }
            AppLog.info("实时连接超过首包期限，丢弃旧 socket 后重建", net: true)
            retryNow()
            return
        }
        discardTransport()
        if phase != .signedOut {
            transition(to: .signedOut)
        }
        guard !currentToken.isEmpty else {
            transition(to: .signedOut)
            return
        }
        if SessionTokenState.shared.phase == .missing {
            SessionTokenState.shared.tokenInstalled()
        }
        socketToken = currentToken
        transition(to: .connecting(attempt: failCount + 1))
        socketGeneration &+= 1
        let generation = socketGeneration

        let usesDirectFallback = preferDirectTransport
            && API.shared.server == API.publicIngressServer
        let host = usesDirectFallback
            ? Self.directFallbackHost
            : API.shared.realtimeServer
        let pathPrefix = usesDirectFallback
            ? ""
            : API.shared.realtimePathPrefix
        let publicIngressConnection = isPublicIngressConnection

        let plainHost = host.replacingOccurrences(of: ":5443", with: ":5180")
        let lanOnly = Self.isLanHost(host)
        let raw = ((plainFallback && lanOnly) ? "ws://\(plainHost)" : "wss://\(host)")
            + pathPrefix
        let nonce = UUID().uuidString
        guard let url = URL(string: "\(raw)/?token=\(API.shared.token)&nonce=\(nonce)") else { return }

        var req = URLRequest(url: url)
        // URLSession is allowed to probe QUIC by default. The WebSocket
        // service is a TCP upgrade endpoint, so an HTTP/3 probe can consume
        // the first-frame deadline while never producing a ready event.
        req.assumesHTTP3Capable = false
        req.setValue(AppInfo.build, forHTTPHeaderField: "X-App-Build")

        req.setValue(AppInfo.deviceKind, forHTTPHeaderField: "X-Device-Kind")
        /* HTTP requests keep X-Device-Id for login/device authorization.
           The websocket shard upgrade path uses a dedicated key so device
           identity cannot collide with the HTTP session middleware. */
        req.setValue(
            AppInfo.deviceId,
            forHTTPHeaderField: "X-Xingyan-Device-Id"
        )
        req.setValue(AppInfo.deviceModel, forHTTPHeaderField: "X-Device-Model")
        let transport = makeRealtimeSession()
        let task = transport.webSocketTask(with: req)
        socketSession = transport
        socket = task
        socketUpAt = Date()
        task.resume()

        let clock = rxClock
        loop = Task.detached { [weak self] in
            while !Task.isCancelled {
                do {
                    let message = try await task.receive()
                    var text = ""
                    switch message {
                    case .string(let t): text = t
                    case .data(let d): text = String(data: d, encoding: .utf8) ?? ""
                    @unknown default: break
                    }
                    if !text.isEmpty {
                        clock.touch()

                        if Self.consumeCallAudioIfAny(text) { continue }

                        if let self = self {
                            let t = text
                            let expectedToken = currentToken
                            Task { @MainActor in
                                guard self.socketToken == expectedToken,
                                      API.shared.token == expectedToken else { return }
                                if !self.connected {
                                    self.transition(to: .socketOpen)
                                    API.shared.markOnline()
                                }
                                self.handle(t)
                            }
                        }
                    } else {
                        clock.touch()
                    }
                } catch {

                    if Task.isCancelled { break }
                    guard let self = self else { break }
                    await self.onSocketDown(
                        generation: generation,
                        lanOnly: lanOnly,
                        reason: error.localizedDescription,
                        forceDirectFallback: !usesDirectFallback
                            && publicIngressConnection
                            && Self.isWebSocketResponseParseFailure(error)
                    )
                    return
                }
            }
        }
        rxClock.touch()

        let firstFrameTimeout: UInt64 = usesDirectFallback ? 5 : 12
        Task { @MainActor [weak self] in
            try? await Task.sleep(
                nanoseconds: firstFrameTimeout * 1_000_000_000
            )
            guard let self,
                  self.socketGeneration == generation,
                  self.socket === task,
                  !self.ready,
                  !Task.isCancelled else { return }
            AppLog.info(
                "实时连接 \(firstFrameTimeout) 秒未收到首包，重新连接",
                net: true
            )
            await self.onSocketDown(
                generation: generation,
                lanOnly: lanOnly,
                reason: "\(firstFrameTimeout) 秒未收到首包",
                noFirstFrame: true,
                forceDirectFallback: !usesDirectFallback
                    && self.isPublicIngressConnection
            )
        }

        heartbeat?.cancel()
        heartbeat = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                if Task.isCancelled { return }
                guard let self = self else { return }
                if Date().timeIntervalSince(self.rxClock.value) > 25 {
                    self.socket?.cancel(with: .goingAway, reason: nil)
                    return
                }
                self.sendJSON(["type": "ping"])
            }
        }
    }

    /// 用户点“正在连接”或线路切换时调用。这里必须同时丢弃 WebSocket
    /// 和承载它的 URLSession，不能只 cancel 单个 task：半开连接会留在
    /// 连接池里，下一次重连仍可能复用同一条坏路径。
    func retryNow() {
        guard !API.shared.token.isEmpty else {
            transition(to: .signedOut)
            return
        }
        AppLog.info("手动重建实时连接", net: true)
        discardTransport()
        failCount = 0
        plainFallback = false
        preferDirectTransport = false
        directTransportFailures = 0
        if phase != .signedOut {
            transition(to: .signedOut)
        }
        _ = API.shared.rotateEndpoint(force: true)
        start()
    }

    private func makeRealtimeSession() -> URLSession {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 30
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        cfg.urlCache = nil
        cfg.httpShouldSetCookies = false
        cfg.httpCookieAcceptPolicy = .never
        cfg.waitsForConnectivity = false
        cfg.httpMaximumConnectionsPerHost = 1
        cfg.httpShouldUsePipelining = false
        cfg.networkServiceType = .responsiveData
        cfg.allowsExpensiveNetworkAccess = true
        cfg.allowsConstrainedNetworkAccess = true
        return URLSession(
            configuration: cfg,
            delegate: SecureURLSessionDelegate(),
            delegateQueue: nil
        )
    }

    private var isPublicIngressConnection: Bool {
        API.shared.server == API.publicIngressServer
    }

    private nonisolated static func isWebSocketResponseParseFailure(_ error: Error) -> Bool {
        guard let error = error as? URLError else { return false }
        return error.code == .cannotParseResponse || error.code == .badServerResponse
    }

    private nonisolated static func consumeCallAudioIfAny(_ text: String) -> Bool {
        guard text.contains("audio") else { return false }
        guard let d = text.data(using: .utf8),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let action = o["action"] as? String,
              action == "audio" || action == "group-audio",
              let b64 = o["data"] as? String,
              let ad = Data(base64Encoded: b64) else { return false }
        if action == "group-audio" {
            GroupAudioPipe.shared.play(ad)
        } else {
            CallAudioPipe.shared.play(ad)
        }
        return true
    }

    private func onSocketDown(
        generation: Int,
        lanOnly: Bool,
        reason: String = "",
        noFirstFrame: Bool = false,
        forceDirectFallback: Bool = false
    ) async {
        guard generation == socketGeneration, socket != nil else { return }
        let currentToken = API.shared.token
        let wasReady = ready
        heartbeat?.cancel()
        heartbeat = nil
        socket?.cancel(with: .goingAway, reason: nil)
        socket = nil
        socketToken = ""
        let failedSession = socketSession
        socketSession = nil
        failedSession?.invalidateAndCancel()
        socketGeneration &+= 1
        let detail = reason.isEmpty ? "" : "｜" + reason
        AppLog.info(
            "实时长连接断了（第 " + String(failCount + 1) + " 次）"
                + detail + "，准备重连",
            net: true
        )

        // A socket that stayed open for 12 seconds without `ready` is still a
        // failed connection. Only a previously ready session earns a reset;
        // otherwise the first-frame timeout would erase the streak forever
        // and endpoint rotation could never run.
        if wasReady, Date().timeIntervalSince(socketUpAt) > 10 {
            failCount = 0
        }

        failCount += 1
        if failCount % 3 == 0, lanOnly { plainFallback.toggle() }

        if failCount % 3 == 0 { _ = API.shared.rotateEndpoint() }

        if preferDirectTransport {
            directTransportFailures += 1
            if directTransportFailures >= 1 {
                directTransportFailures = 0
                preferDirectTransport = false
                AppLog.info("实时源站连接未建立，立即回到公网入口", net: true)
            }
        } else if forceDirectFallback {
            preferDirectTransport = true
            directTransportFailures = 0
            AppLog.info("实时握手失败，切换到源站直连", net: true)
        }

        var sessionValid = false
        if failCount >= 2, failCount % 2 == 0 {
            do {
                sessionValid = try await API.shared.session().ok
            } catch APIError.otherLogin {
                AppLog.info("实时通道校验发现账号已在别处登录，停止重连", net: true)
                SessionTokenState.shared.rejected(.displaced(device: ""))
                stop()
                transition(to: .requiresLogin)
                return
            } catch {
                sessionValid = false
            }
        }
        if SessionTokenState.shared.phase == .validating
            || SessionTokenState.shared.phase == .active {
            SessionTokenState.shared.networkDegraded()
        }

        // 实时通道按微信式短租约恢复：前台最多等 5 秒，避免一次入口抖动
        // 把账号留在几十秒的“正在连接”里；仍保留轻微抖动防止连接风暴。
        let ceiling: Double
        if noFirstFrame, failCount <= 2 {
            ceiling = 1.2
        } else if sessionValid && Date().timeIntervalSince(socketUpAt) < 3 {
            ceiling = min(5.0, 1.0 + Double(failCount) * 0.5)
        } else {
            ceiling = min(5.0, 1.0 + Double(failCount) * 0.65)
        }
        let floor = min(ceiling, max(0.35, ceiling * 0.5))
        let wait = Double.random(in: floor...ceiling)
        transition(to: .recovering(attempt: failCount, retryAfter: wait))
        AppLog.info("实时重连 " + String(format: "%.2f", wait) + " 秒后开始", net: true)
        try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
        if Task.isCancelled { return }
        guard socket == nil,
              socketToken.isEmpty,
              API.shared.token == currentToken else { return }
        start()
    }

    func sendJSON(_ obj: [String: Any]) {
        guard let socket = socket,
              let data = try? JSONSerialization.data(withJSONObject: obj),
              let text = String(data: data, encoding: .utf8) else { return }
        socket.send(.string(text)) { _ in }
    }

    func waitUntilReady(timeout: TimeInterval) async -> Bool {
        let token = API.shared.token
        guard !token.isEmpty else { return false }
        let deadline = Date().addingTimeInterval(max(0.5, timeout))
        while Date() < deadline {
            if ready, connected, socketToken == token { return true }
            if !connected || socketToken != token { start() }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
        return ready && connected && socketToken == token
    }

    func stop() {
        discardTransport()
        socketToken = ""
        heartbeat?.cancel()
        heartbeat = nil
        loop?.cancel()
        loop = nil
        preferDirectTransport = false
        directTransportFailures = 0
        publishTask?.cancel()
        publishTask = nil
        pending = nil
        detailChatId = ""
        detailChatEventHandler = nil
        ackTask?.cancel()
        ackTask = nil
        ackPending.removeAll()
        event = PushEvent()
        transition(to: .signedOut)
    }

    private func discardTransport() {
        socketGeneration &+= 1
        loop?.cancel()
        loop = nil
        heartbeat?.cancel()
        heartbeat = nil
        socketToken = ""
        socket?.cancel(with: .goingAway, reason: nil)
        socket = nil
        let transport = socketSession
        socketSession = nil
        transport?.invalidateAndCancel()
    }

    private func transition(to next: RealtimePhase) {
        guard next != phase else { return }
        let allowed: Bool
        switch (phase, next) {
        case (.signedOut, .connecting),
             (.signedOut, .requiresLogin),
             (.connecting, .socketOpen),
             (.connecting, .recovering),
             (.connecting, .requiresLogin),
             (.socketOpen, .ready),
             (.socketOpen, .recovering),
             (.socketOpen, .requiresLogin),
             (.ready, .recovering),
             (.ready, .requiresLogin),
             (.recovering, .connecting),
             (.recovering, .requiresLogin),
             (.requiresLogin, .connecting),
             (_, .signedOut):
            allowed = true
        default:
            allowed = false
        }
        if allowed {
            phase = next
        } else {
            AppLog.info("忽略非法实时状态迁移 \(phase) → \(next)", net: true)
        }
    }

    private func ensurePathMonitor() {
        guard !pathMonitorStarted else { return }
        pathMonitorStarted = true
        pathMonitor.pathUpdateHandler = { [weak self] path in
            let ok = path.status == .satisfied
            let kind: String
            if path.usesInterfaceType(.wifi) { kind = "wifi" }
            else if path.usesInterfaceType(.cellular) { kind = "cellular" }
            else if path.usesInterfaceType(.wiredEthernet) { kind = "wired" }
            else { kind = "other" }
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                let recovered = ok && !self.pathSatisfied
                let switched = ok && !self.lastPathKind.isEmpty && kind != self.lastPathKind
                if self.networkAvailable != ok {
                    self.networkAvailable = ok
                }
                self.pathSatisfied = ok
                self.lastPathKind = kind
                if switched, !API.shared.token.isEmpty {
                    AppLog.info("网络线路已切换，重新探测并建立长连接", net: true)
                    self.failCount = 0
                    self.discardTransport()
                    let probe = await API.shared.probe("/api/version")
                    if !probe.hasPrefix("成功 HTTP 2") {
                        _ = API.shared.rotateEndpoint(force: true)
                    }
                    self.start()
                    return
                }
                if recovered, !API.shared.token.isEmpty, !self.connected {
                    AppLog.info("网络已恢复，立即重建实时连接", net: true)
                    self.failCount = 0
                    self.discardTransport()
                    self.start()
                }
            }
        }
        pathMonitor.start(queue: pathQueue)
    }

    private func handle(_ text: String) {
        guard let data = text.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        var ev = PushEvent()
        ev.type = (obj["type"] as? String) ?? ""
        if ev.type == "socketReady" {
            directTransportFailures = 0
            SessionTokenState.shared.authenticated()
            transition(to: .ready)
            API.shared.markOnline()
            let readyMS = Int(
                max(0, Date().timeIntervalSince(socketUpAt)) * 1000
            )
            AppLog.info("实时连接就绪 \(readyMS) ms", net: true)
            return
        }
        if ev.type == "ready" {
            directTransportFailures = 0
            SessionTokenState.shared.authenticated()
            transition(to: .ready)
            API.shared.markOnline()
        }
        ev.action = (obj["action"] as? String) ?? ""
        ev.userId = (obj["userId"] as? String) ?? ""
        ev.nickname = (obj["nickname"] as? String) ?? ""
        ev.chatId = (obj["chatId"] as? String) ?? ""
        ev.messageId = (obj["messageId"] as? String) ?? ""
        ev.seq = (obj["seq"] as? NSNumber)?.intValue ?? 0
        ev.deliveredSeq = (obj["deliveredSeq"] as? NSNumber)?.intValue ?? 0
        ev.readSeq = (obj["readSeq"] as? NSNumber)?.intValue ?? 0
        ev.cleared = (obj["cleared"] as? Bool) ?? false
        ev.clearedSeq = (obj["clearedSeq"] as? NSNumber)?.intValue ?? 0
        ev.hidden = obj["hidden"] as? Bool
        if let rawChat = obj["chat"] as? [String: Any],
           let chatData = try? JSONSerialization.data(withJSONObject: rawChat),
           let decodedChat = try? JSONDecoder().decode(Chat.self, from: chatData) {
            ev.chat = decodedChat
        }
        if let m = obj["message"] as? [String: Any] {
            ev.fromId = (m["senderId"] as? String) ?? ""
            if let messageData = try? JSONSerialization.data(withJSONObject: m) {
                ev.message = try? JSONDecoder().decode(Message.self, from: messageData)
            }

            if ev.chatId.isEmpty { ev.chatId = (m["chatId"] as? String) ?? "" }

            if let cid = m["chatId"] as? String ?? obj["chatId"] as? String,
               let sq = (m["seq"] as? NSNumber)?.intValue {
                ackDelivery(chatId: cid, seq: sq)
            }
        }
        if let b = obj["balance"] as? Double { ev.balance = b }
        else if let b = obj["balance"] as? Int { ev.balance = Double(b) }

        if let u = obj["user"] as? [String: Any],
           let d = try? JSONSerialization.data(withJSONObject: u),
           let decoded = try? JSONDecoder().decode(User.self, from: d) {
            ev.user = decoded
        }
        if let rawEdge = obj["edge"] as? [String: Any] {
            ev.relationshipEdge = RelationshipEdge(rawEdge)
        }
        ev.announce = (obj["text"] as? String) ?? ""

        ev.patFrom = (obj["userId"] as? String) ?? ""
        ev.patTo = (obj["targetId"] as? String) ?? ""

        if let ids = obj["ids"] as? [String] { ev.burnIds = ids }

        if let lv = obj["levels"] as? [String: Any] {
            var out: [String: Double] = [:]
            lv.forEach { k, v in if let n = v as? NSNumber { out[k] = n.doubleValue } }
            ev.callLevels = out
        }

        ev.pairCode = (obj["pairCode"] as? String) ?? ""
        ev.pairDevice = (obj["pairDevice"] as? String) ?? ""
        if ev.type == "pair", !ev.pairCode.isEmpty {
            PushCenter.shared.showPairRequest(code: ev.pairCode, device: ev.pairDevice)
        }

        if ev.type == "kick" {
            let dev = (obj["device"] as? String) ?? ""
            let at = (obj["at"] as? Double) ?? 0
            OtherLogin.shared.trigger(device: dev, atMillis: at)
        }
        if let ca = obj["callActive"] as? Bool { ev.callActive = ca }
        if let n = obj["momentUnread"] as? Int { ev.momentUnread = n }
        if let n = obj["momentUnreadDelta"] as? Int { ev.momentUnreadDelta = n }
        ev.momentId = (obj["momentId"] as? String) ?? ""
        if let n = obj["momentNoticeUnread"] as? Int {
            ev.momentNoticeUnread = n
        } else if ev.type == "moment-notice",
                  let n = obj["unread"] as? Int {
            ev.momentNoticeUnread = n
        }

        if let n = obj["notice"] as? [String: Any] { ev.momentNotice = MomentNotice(json: n) }
        if let rows = obj["notices"] as? [[String: Any]] {
            ev.momentNoticeItems = rows.map { MomentNotice(json: $0) }
        }
        if let n = obj["friendRequests"] as? Int { ev.friendRequests = n }
        if let t = obj["transfer"] as? [String: Any] {
            ev.transferFromId = (t["fromId"] as? String) ?? ""
            ev.transferStatus = (t["status"] as? String) ?? ""
            if let a = t["amount"] as? Double { ev.transferAmount = a }
            else if let a = t["amount"] as? Int { ev.transferAmount = Double(a) }
        }

        ev.callId = (obj["callId"] as? String) ?? ""
        ev.callAction = (obj["action"] as? String) ?? ""
        ev.callMedia = (obj["media"] as? String) ?? ""
        ev.callPeerId = (obj["peerId"] as? String) ?? ""
        ev.callOwnerId = (obj["ownerId"] as? String) ?? ""
        ev.callPeerName = (obj["peerName"] as? String) ?? ""
        ev.callPeerAvatar = (obj["peerAvatar"] as? String) ?? ""
        ev.callError = (obj["error"] as? String) ?? ""
        ev.callPeerMuted = (obj["muted"] as? Bool) ?? false
        ev.callPeerCameraOff = (obj["camOff"] as? Bool) ?? false
        ev.callPeerVideo = (obj["video"] as? Bool) ?? false
        ev.callRoomId = (obj["roomId"] as? String) ?? ""
        ev.callChatId = (obj["chatId"] as? String) ?? ""
        if let arr = obj["roster"] as? [[String: Any]] {
            ev.callRoster = arr.map {
                GroupCallMember(userId: ($0["userId"] as? String) ?? "",
                                name: ($0["name"] as? String) ?? "",
                                avatar: ($0["avatar"] as? String) ?? "",
                                muted: ($0["muted"] as? Bool) ?? false)
            }
        }
        ev.callReason = (obj["reason"] as? String) ?? ""
        if let same = obj["same"] as? Bool { ev.callSameNetwork = same }

        ev.roomId = (obj["roomId"] as? String) ?? ""
        ev.liveAction = (obj["action"] as? String) ?? ""
        ev.liveText = (obj["text"] as? String) ?? ""
        ev.liveFrom = (obj["from"] as? String) ?? ""
        if let w = obj["watching"] as? Int { ev.watching = w }
        if let l = obj["likes"] as? Int { ev.likes = l }
        ev.liveFromId = (obj["from"] as? String) ?? ""
        ev.liveSigKind = (obj["sigKind"] as? String) ?? ""
        if let sdp = obj["sdp"] as? [String: Any] { ev.liveSDP = (sdp["sdp"] as? String) ?? "" }
        if let cand = obj["candidate"] as? [String: Any],
           let d2 = try? JSONSerialization.data(withJSONObject: cand),
           let t2 = String(data: d2, encoding: .utf8) { ev.liveCandidate = t2 }

        if let sdp = obj["sdp"] as? [String: Any] {
            ev.callSDP = (sdp["sdp"] as? String) ?? ""
            ev.callSDPType = (sdp["type"] as? String) ?? ""
        }
        if let audio = obj["data"] as? String, !audio.isEmpty { ev.callAudioData = audio }
        if let cand = obj["candidate"] as? [String: Any],
           let data = try? JSONSerialization.data(withJSONObject: cand),
           let text = String(data: data, encoding: .utf8) {
            ev.callCandidate = text
        }
        if ev.type == "musicPresence" {
            NotificationCenter.default.post(
                name: .chrisMusicPresenceChanged,
                object: nil
            )
        }

        if Self.isChatStateEvent(ev.type) {
            tick += 1
            ev.tick = tick
            chatEventHandler?(ev)
            if ev.chatId == detailChatId {
                detailChatEventHandler?(ev)
            }
        }

        let important = ["ui", "friend", "relationship", "call", "callState",
                         "transfer", "transferRemind", "toast", "moment",
                         "profile", "pair"]
        if important.contains(ev.type) {
            pending = nil
            if ev.tick == 0 {
                tick += 1
                ev.tick = tick
            }
            event = ev
            return
        }
        if publishTask == nil {
            if ev.tick == 0 {
                tick += 1
                ev.tick = tick
            }
            event = ev
            publishTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 250_000_000)
                guard let self = self, !Task.isCancelled else { return }
                self.publishTask = nil
                if let p = self.pending {
                    self.pending = nil
                    self.tick += 1
                    var merged = p
                    merged.tick = self.tick
                    self.event = merged
                }
            }
        } else {
            pending = ev
        }
    }
}

import SwiftUI
import UIKit
import UserNotifications
import AudioToolbox

enum LocalNotify {
    static var settings = NotifySettings()
    private static var messageSoundID: SystemSoundID = 0
    private static let messageSoundName = "xingyan_message.wav"

    static func prepare() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        prepareCallCategory()
    }

    static let callCategory = "chris.call"

    static func prepareCallCategory() {
        let answer = UNNotificationAction(identifier: "call.answer", title: "接听", options: [.foreground])
        let reject = UNNotificationAction(identifier: "call.reject", title: "拒绝", options: [.destructive])
        let cat = UNNotificationCategory(identifier: callCategory, actions: [answer, reject],
                                         intentIdentifiers: [], options: [])
        UNUserNotificationCenter.current().setNotificationCategories([cat])
    }

    static func incomingCall(callId: String, peerName: String, video: Bool) {
        let c = UNMutableNotificationContent()
        c.title = video ? "视频通话" : "语音通话"
        c.body = (peerName.isEmpty ? "有人" : peerName) + "邀请你" + (video ? "视频" : "语音") + "通话"
        c.sound = .default
        c.categoryIdentifier = callCategory
        c.userInfo = ["callId": callId, "kind": "call"]
        if #available(iOS 15.0, *) { c.interruptionLevel = .timeSensitive }
        let req = UNNotificationRequest(identifier: "call-" + callId, content: c, trigger: nil)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
    }

    static func clearCall(callId: String) {
        guard !callId.isEmpty else { return }
        let ids = ["call-" + callId]
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ids)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    static func refresh() async {
        settings = await API.shared.notifySettings()
    }

    static func mutedNow() -> Bool {
        let a = settings.muteStart, b = settings.muteEnd
        guard !a.isEmpty, !b.isEmpty else { return false }
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        guard let s = f.date(from: a), let e = f.date(from: b) else { return false }
        let cal = Calendar.current
        let now = cal.dateComponents([.hour, .minute], from: Date())
        let cur = (now.hour ?? 0) * 60 + (now.minute ?? 0)
        let sv = cal.dateComponents([.hour, .minute], from: s)
        let ev = cal.dateComponents([.hour, .minute], from: e)
        let start = (sv.hour ?? 0) * 60 + (sv.minute ?? 0)
        let end = (ev.hour ?? 0) * 60 + (ev.minute ?? 0)
        if start == end { return false }
        return start < end ? (cur >= start && cur < end) : (cur >= start || cur < end)
    }

    static func vibrateForMutedChat() {
        guard settings.on, settings.vibrate, !mutedNow() else { return }
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
    }

    @discardableResult
    static func incoming(title: String,
                         body: String,
                         chatId: String = "",
                         msgId: String = "",
                         badge: Int = 0,
                         count: Int = 1,
                         isGroup: Bool = false,
                         sender: String = "",
                         notificationIdentifier: String = "",
                         notificationKind: String = "",
                         systemNotification: Bool = true) -> Bool {
        guard settings.on else { return false }
        guard !mutedNow() else { return false }
        if settings.sound { playMessageSound() }
        if settings.vibrate { AudioServicesPlaySystemSound(kSystemSoundID_Vibrate) }
        // 恢复线上旧横幅：前台收到非当前会话的新消息也创建系统通知。
        let iconBadge = max(0, min(999, badge))
        DispatchQueue.main.async {
            UIApplication.shared.applicationIconBadgeNumber = iconBadge
        }
        guard systemNotification else { return true }
        let mergedCount = max(1, min(999, count))
        let shownTitle = mergedCount > 1
            ? title + " · \(mergedCount) " + Tr("条新消息")
            : title
        let cleanBody = body.trimmingCharacters(in: .whitespacesAndNewlines)
        let senderPrefix = sender + "："
        let shownBody = isGroup && !sender.isEmpty
            && !cleanBody.hasPrefix(senderPrefix)
            ? senderPrefix + cleanBody
            : cleanBody
        let c = UNMutableNotificationContent()
        c.title = shownTitle
        c.body = settings.showDetail ? shownBody : Tr("你收到一条新消息")
        if settings.sound {
            c.sound = UNNotificationSound(
                named: UNNotificationSoundName(messageSoundName)
            )
        }

        c.badge = NSNumber(value: iconBadge)
        c.summaryArgument = sender.isEmpty ? title : sender
        c.summaryArgumentCount = mergedCount

        var userInfo: [AnyHashable: Any] = [:]
        if !chatId.isEmpty {
            userInfo["chatId"] = chatId
            userInfo["messageId"] = msgId
        }
        if !notificationKind.isEmpty {
            userInfo["kind"] = notificationKind
        }
        if !userInfo.isEmpty {
            c.userInfo = userInfo
        }

        if !chatId.isEmpty { c.threadIdentifier = chatId }
        let id: String
        // Reusing the conversation id makes iOS replace the previous request.
        // The sound still plays, but repeated messages stop presenting a
        // banner. Keep the thread grouped by chat while every message gets its
        // own request identity.
        if !notificationIdentifier.isEmpty { id = notificationIdentifier }
        else if !msgId.isEmpty { id = "msg-" + msgId }
        else { id = "msg-" + UUID().uuidString }
        let req = UNNotificationRequest(identifier: id, content: c, trigger: nil)
        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
        return true
    }

    private static func playMessageSound() {
        if messageSoundID == 0,
           let url = Bundle.main.url(forResource: "xingyan_message",
                                     withExtension: "wav") {
            AudioServicesCreateSystemSoundID(url as CFURL, &messageSoundID)
        }
        if messageSoundID != 0 {
            AudioServicesPlaySystemSound(messageSoundID)
        } else {
            AudioServicesPlaySystemSound(1007)
        }
    }

    private static var lastNotified: [String: String] = [:]
    private static var lastNotifiedAt: [String: String] = [:]
    private static var lastNotifiedLoaded = false
    private static let notifyLock = NSLock()

    private static func loadLastNotifiedLocked() {
        guard !lastNotifiedLoaded else { return }
        lastNotifiedLoaded = true
        if let d = UserDefaults.standard.dictionary(forKey: "chris.lastNotified") as? [String: String] {
            lastNotified = d
        }
        if let d = UserDefaults.standard.dictionary(forKey: "chris.lastNotifiedAt") as? [String: String] {
            lastNotifiedAt = d
        }
    }

    private static func saveLastNotifiedLocked() {
        UserDefaults.standard.set(lastNotified, forKey: "chris.lastNotified")
        UserDefaults.standard.set(lastNotifiedAt, forKey: "chris.lastNotifiedAt")
    }

    static func shouldNotify(chatId: String, msgId: String, at: String?) -> Bool {
        shouldNotify(streamKey: chatId, eventId: msgId, at: at)
    }

    static func shouldNotifyMoment(noticeId: String, at: String?) -> Bool {
        guard !noticeId.isEmpty else { return false }
        return shouldNotify(
            streamKey: "moment:" + noticeId,
            eventId: noticeId,
            at: at
        )
    }

    private static func shouldNotify(streamKey: String,
                                     eventId: String,
                                     at: String?) -> Bool {
        guard !streamKey.isEmpty else { return true }
        notifyLock.lock()
        defer { notifyLock.unlock() }
        loadLastNotifiedLocked()
        if !eventId.isEmpty, lastNotified[streamKey] == eventId { return false }
        if let d = TimeFmt.date(at), Date().timeIntervalSince(d) > 120 { return false }
        if let at, !at.isEmpty,
           let incoming = TimeFmt.date(at),
           let previousRaw = lastNotifiedAt[streamKey],
           let previous = TimeFmt.date(previousRaw),
           incoming < previous {
            return false
        }
        if !eventId.isEmpty {
            lastNotified[streamKey] = eventId
            if let at, !at.isEmpty {
                lastNotifiedAt[streamKey] = at
            }
            saveLastNotifiedLocked()
        }
        return true
    }

    static func clearChat(_ chatId: String) {
        guard !chatId.isEmpty else { return }
        UNUserNotificationCenter.current().getDeliveredNotifications { list in
            let ids = list.filter { ($0.request.content.userInfo["chatId"] as? String) == chatId }
                .map { $0.request.identifier }
            if !ids.isEmpty {
                UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ids)
            }
        }
        notifyLock.lock()
        defer { notifyLock.unlock() }
        loadLastNotifiedLocked()
        lastNotified[chatId] = nil
        lastNotifiedAt[chatId] = nil
        saveLastNotifiedLocked()
    }

    static func clearMomentNotices() {
        UNUserNotificationCenter.current().getDeliveredNotifications { list in
            let ids = list.filter {
                ($0.request.content.userInfo["kind"] as? String) == "moment"
                    || $0.request.identifier.hasPrefix("moment-")
            }.map(\.request.identifier)
            if !ids.isEmpty {
                UNUserNotificationCenter.current()
                    .removeDeliveredNotifications(withIdentifiers: ids)
            }
        }
    }
}

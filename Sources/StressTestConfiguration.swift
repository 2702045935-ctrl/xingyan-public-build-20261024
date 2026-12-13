import Foundation

/// Shared switchboard for opt-in device stress fixtures. These values only
/// change synthetic, local data and never alter the backend or normal caches.
enum StressTestConfiguration {
    private static let environment = ProcessInfo.processInfo.environment
    private static let profile = (
        environment["XINGYAN_STRESS_PROFILE"]
            ?? (Bundle.main.object(
                forInfoDictionaryKey: "XINGYAN_STRESS_PROFILE"
            ) as? String)
            ?? ""
    ).lowercased()
    private static let allPressure = profile == "all-pressure"
    private static let eagerMessages100K = profile == "messages-100000-eager"
    private static let turbulenceProfile = profile == "messages-turbulence"
    private static let largeGroupPressure = profile == "group-300000-members-10000"
        || profile == "group-2000000-members-10000"
    private static let extremeGroupPressure = profile == "group-2000000-members-10000"
    private static let mediaCatalogPressure = profile == "media-100000"
    private static let hardCap = 7_000_000
    private static let maxStressGroups = 50_000

    private static func value(_ key: String) -> Int? {
        if let raw = environment[key], let number = Int(raw) {
            return max(0, min(hardCap, number))
        }
        if let number = Bundle.main.object(forInfoDictionaryKey: key) as? NSNumber {
            return max(0, min(hardCap, number.intValue))
        }
        if let raw = Bundle.main.object(forInfoDictionaryKey: key) as? String,
           let number = Int(raw) {
            return max(0, min(hardCap, number))
        }
        if let number = UserDefaults.standard.object(forKey: key) as? NSNumber {
            return max(0, min(hardCap, number.intValue))
        }
        return nil
    }

    private static func profileValue(_ prefix: String) -> Int? {
        guard profile.hasPrefix(prefix) else { return nil }
        let suffix = profile.dropFirst(prefix.count)
        guard let value = Int(suffix) else { return nil }
        return max(0, min(hardCap, value))
    }

    static let chatCount: Int = {
        value("XINGYAN_CHAT_STRESS")
            ?? profileValue("chats-")
            ?? (profile == "full-100000" || allPressure ? 100_000 : 0)
    }()

    static let chatLayoutChaos: Bool = {
        let raw = environment["XINGYAN_CHAT_LAYOUT_CHAOS"] ?? ""
        return allPressure
            || ["1", "true", "yes", "on"].contains(raw.lowercased())
    }()

    static let messageTurbulence: Bool = {
        let raw = environment["XINGYAN_MESSAGE_TURBULENCE"] ?? ""
        return allPressure
            || turbulenceProfile
            || ["1", "true", "yes", "on"].contains(raw.lowercased())
    }()

    static let messageCount: Int = {
        value("XINGYAN_MESSAGE_STRESS")
            ?? profileValue("messages-")
            ?? profileValue("chat-")
            ?? (allPressure ? 3_000_000 : nil)
            ?? (turbulenceProfile ? 10_000 : nil)
            ?? (extremeGroupPressure ? 2_000_000
                : largeGroupPressure ? 300_000
                : (eagerMessages100K || profile == "full-100000" ? 100_000 : 0))
    }()

    static let momentCount: Int = {
        value("XINGYAN_MOMENT_STRESS")
            ?? profileValue("moments-")
            ?? (profile == "full-100000" || allPressure ? 100_000 : 0)
    }()

    static let momentStressInitialCount: Int = {
        guard momentCount > 0 else { return 0 }
        let raw = environment["XINGYAN_MOMENT_STRESS_PRELOAD"].flatMap(Int.init) ?? 120
        return max(1, min(momentCount, min(hardCap, raw)))
    }()

    static let contactCount: Int = {
        value("XINGYAN_CONTACT_STRESS")
            ?? profileValue("contacts-")
            ?? (allPressure ? 100_000 : 0)
            ?? 0
    }()

    static let nearbyCount: Int = {
        value("XINGYAN_NEARBY_STRESS")
            ?? profileValue("nearby-")
            ?? (allPressure ? 10_000 : nil)
            ?? (profile == "full-100000" ? 1_000 : 0)
    }()

    static let gameCount: Int = {
        value("XINGYAN_GAME_STRESS")
            ?? profileValue("games-")
            ?? (allPressure ? 300_000 : nil)
            ?? (profile == "full-100000" || mediaCatalogPressure ? 100_000 : 0)
    }()

    static let musicTrackCount: Int = {
        value("XINGYAN_MUSIC_STRESS")
            ?? profileValue("music-")
            ?? (allPressure ? 100_000 : nil)
            ?? (profile == "full-100000" || mediaCatalogPressure ? 100_000 : 0)
    }()

    static let groupPickerCount: Int = {
        value("XINGYAN_GROUP_PICKER_STRESS")
            ?? (allPressure ? 10_000 : 0)
    }()

    static let messageGroupCount: Int = {
        let raw = environment["XINGYAN_STRESS_GROUPS"].flatMap(Int.init)
            ?? (allPressure ? 20_000 : 1)
        return messageCount > 0 ? max(1, min(maxStressGroups, raw)) : 0
    }()

    static let memberCount: Int = {
        if largeGroupPressure { return 10_000 }
        let raw = environment["XINGYAN_STRESS_MEMBERS"].flatMap(Int.init)
            ?? (allPressure ? 10_000 : 8)
        return max(1, min(10_000, raw))
    }()

    static let autoOpenMessageChat: Bool = {
        if eagerMessages100K { return false }
        if allPressure { return true }
        if let raw = environment["XINGYAN_STRESS_AUTO_OPEN"] {
            return ["1", "true", "yes", "on"].contains(raw.lowercased())
        }
        return messageCount > 0
    }()

    /// Opt-in destructive performance test: materialise the complete message
    /// fixture in memory instead of generating only the visible history window.
    static let eagerMessageMaterialization: Bool = {
        if eagerMessages100K { return true }
        let raw = environment["XINGYAN_STRESS_EAGER"] ?? ""
        return ["1", "true", "yes", "on"].contains(raw.lowercased())
    }()
}

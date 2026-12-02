import Foundation

/// Local-only pressure fixture for the nearby-people projection. It exercises
/// filtering, distance ordering, map annotations and the bubble wall without
/// writing synthetic users or locations to the backend.
enum NearbyStressFixture {
    static let count = StressTestConfiguration.nearbyCount
    static let isActive = count > 0
    /// Resident preview rows used by map/radar surfaces. The scrolling list
    /// addresses the complete population through `person(at:)`.
    static let retainedLimit = count

    private static let names = [
        "安", "白", "陈", "邓", "方", "高", "何", "黄", "江", "孔",
        "李", "林", "刘", "马", "潘", "钱", "任", "孙", "唐", "王",
        "吴", "徐", "杨", "张", "赵", "周", "郑", "冯", "许", "谢"
    ]

    private static let moods = [
        "在上海附近散步", "刚下班，想认识新朋友", "周末去看展",
        "喜欢咖啡和摄影", "今天心情不错", "在附近跑步",
        "想找个人聊聊天", "路过这座城市"
    ]

    static let all: [NearbyPerson] = (0..<retainedLimit).compactMap(person(at:))

    static func person(at index: Int) -> NearbyPerson? {
        guard index >= 0, index < count else { return nil }
        let female = index % 2 == 0
        let km = 0.08 + Double(index % 490) / 100
        return NearbyPerson(
            id: "stress-nearby-\(index)",
            nickname: "\(names[index % names.count])附近\(index + 1)",
            avatar: StressAvatarFixture.path(index),
            gender: female ? "female" : "male",
            region: "上海",
            bio: "",
            moodText: moods[index % moods.count],
            moments: index % 37,
            online: index % 4 == 0,
            friend: false,
            km: km,
            bearing: Double((index * 47) % 360),
            accuracy: Double(20 + index % 80),
            minutes: index % 180,
            lastSeenSeconds: index % 6 == 0 ? index % 60 : index % 3600
        )
    }

    static func visibleCount(gender: String, maxKm: Double) -> Int {
        guard isActive else { return 0 }
        let positionsPerCycle = max(
            0,
            min(490, Int(floor(max(0, maxKm - 0.08) * 100)) + 1)
        )
        guard positionsPerCycle > 0 else { return 0 }
        let perCycle: Int
        switch gender {
        case "female": perCycle = (positionsPerCycle + 1) / 2
        case "male": perCycle = positionsPerCycle / 2
        default: perCycle = positionsPerCycle
        }
        let fullCycles = count / 490
        let remainder = count % 490
        let remainderEnd = min(remainder, positionsPerCycle)
        let remainderCount: Int
        switch gender {
        case "female": remainderCount = (remainderEnd + 1) / 2
        case "male": remainderCount = remainderEnd / 2
        default: remainderCount = remainderEnd
        }
        return fullCycles * perCycle + remainderCount
    }

    static func person(rank: Int, gender: String, maxKm: Double) -> NearbyPerson? {
        let total = visibleCount(gender: gender, maxKm: maxKm)
        guard rank >= 0, rank < total else { return nil }
        let positionsPerCycle = max(
            0,
            min(490, Int(floor(max(0, maxKm - 0.08) * 100)) + 1)
        )
        let perCycle: Int
        switch gender {
        case "female": perCycle = (positionsPerCycle + 1) / 2
        case "male": perCycle = positionsPerCycle / 2
        default: perCycle = positionsPerCycle
        }
        let cycle = rank / max(1, perCycle)
        let within = rank % max(1, perCycle)
        let position: Int
        switch gender {
        case "female": position = within * 2
        case "male": position = within * 2 + 1
        default: position = within
        }
        return person(at: cycle * 490 + position)
    }

    static func people(gender: String, maxKm: Double) -> [NearbyPerson] {
        all.lazy
            .filter { person in
                let genderMatches = gender == "all" || person.gender == gender
                return genderMatches && (person.km ?? 0) <= maxKm
            }
            .sorted { ($0.km ?? 0) < ($1.km ?? 0) }
            .map { $0 }
    }

    static func user(_ person: NearbyPerson) -> User {
        User(
            id: person.id,
            nickname: person.nickname,
            avatar: person.avatar
        )
    }
}

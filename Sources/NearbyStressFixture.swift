import Foundation

/// Local-only pressure fixture for the nearby-people projection. It exercises
/// filtering, distance ordering, map annotations and the bubble wall without
/// writing synthetic users or locations to the backend.
enum NearbyStressFixture {
    static let count = StressTestConfiguration.nearbyCount
    static let isActive = count > 0
    /// Keep the synthetic population addressable without mounting 100k cards
    /// into the bubble wall. This mirrors a real service-side result page.
    static let retainedLimit = min(count, 600)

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

    static let all: [NearbyPerson] = (0..<retainedLimit).map { index in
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

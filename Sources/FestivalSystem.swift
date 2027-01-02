import SwiftUI
import UIKit

private func festivalCopy(
    _ zh: String,
    _ en: String,
    _ ru: String
) -> String {
    if Lang.isEnglish { return en }
    if Lang.isRussian { return ru }
    if Lang.isJapanese { return Tr(zh) }
    return zh
}

enum FestivalKind: String, CaseIterable {
    case newYear
    case springFestival
    case lanternFestival
    case valentine
    case womenDay
    case qingming
    case laborDay
    case childrenDay
    case dragonBoat
    case qixi
    case midAutumn
    case nationalDay
    case doubleNinth
    case winter
    case christmas
}

extension FestivalKind {
    var previewTitle: String {
        switch self {
        case .newYear:
            return festivalCopy("元旦与跨年", "New Year", "Новый год")
        case .springFestival:
            return festivalCopy("春节与除夕", "Spring Festival", "Праздник весны")
        case .lanternFestival:
            return festivalCopy("元宵节", "Lantern Festival", "Праздник фонарей")
        case .valentine:
            return festivalCopy("情人节", "Valentine's Day", "День святого Валентина")
        case .womenDay:
            return festivalCopy("妇女节", "Women's Day", "8 Марта")
        case .qingming:
            return festivalCopy("清明节", "Qingming Festival", "Цинмин")
        case .laborDay:
            return festivalCopy("劳动节", "Workers' Day", "Праздник труда")
        case .childrenDay:
            return festivalCopy("儿童节", "Children's Day", "День защиты детей")
        case .dragonBoat:
            return festivalCopy("端午节", "Dragon Boat Festival", "Дуаньу")
        case .qixi:
            return festivalCopy("七夕", "Qixi Festival", "Циси")
        case .midAutumn:
            return festivalCopy("中秋节", "Mid-Autumn Festival", "Праздник середины осени")
        case .nationalDay:
            return festivalCopy("国庆节", "National Day", "Национальный день")
        case .doubleNinth:
            return festivalCopy("重阳节", "Double Ninth Festival", "Чунъян")
        case .winter:
            return festivalCopy("冬季飘雪", "Winter Snow", "Зимний снег")
        case .christmas:
            return festivalCopy("平安夜与圣诞节", "Christmas", "Рождество")
        }
    }

    var previewDetail: String {
        switch self {
        case .newYear:
            return festivalCopy("红金烟火与灯火 · 主页和聊天页", "Vermilion, gold and fireworks · Main pages and Chats", "Красное золото и фейерверки · Главные экраны и чаты")
        case .springFestival:
            return festivalCopy("新岁灯火与朱红 · 会话页与我的页", "New-year lanterns and vermilion · Chats and Me", "Фонари и красный · Чаты и профиль")
        case .lanternFestival:
            return festivalCopy("天灯与琥珀微光 · 会话页与我的页", "Sky lanterns and amber glow · Chats and Me", "Небесные фонари и янтарь · Чаты и профиль")
        case .valentine:
            return festivalCopy("花瓣微光与玫瑰 · 会话页与我的页", "Petals and rose glow · Chats and Me", "Лепестки и розовое сияние · Чаты и профиль")
        case .womenDay:
            return festivalCopy("春日花影与柔紫 · 会话页与我的页", "Spring blossoms and soft violet · Chats and Me", "Весенние цветы и сирень · Чаты и профиль")
        case .qingming:
            return festivalCopy("细雨青岚与青玉 · 会话页与我的页", "Fine rain and jade mist · Chats and Me", "Дождь и нефритовая дымка · Чаты и профиль")
        case .laborDay:
            return festivalCopy("晨光湛蓝与晴空 · 会话页与我的页", "Blue sunrise and clear sky · Chats and Me", "Голубой рассвет · Чаты и профиль")
        case .childrenDay:
            return festivalCopy("晴空泡泡与糖果色 · 会话页与我的页", "Bubbles and candy sky · Chats and Me", "Пузыри и конфетное небо · Чаты и профиль")
        case .dragonBoat:
            return festivalCopy("碧水涟漪与粽叶 · 会话页与我的页", "Water ripples and reed green · Chats and Me", "Водная рябь и зелёный · Чаты и профиль")
        case .qixi:
            return festivalCopy("星河与鹊桥微光 · 会话页与我的页", "Starry river and starlight · Chats and Me", "Звёздная река · Чаты и профиль")
        case .midAutumn:
            return festivalCopy("月华与桂香 · 会话页与我的页", "Moonlight and autumn gold · Chats and Me", "Лунный свет и золото · Чаты и профиль")
        case .nationalDay:
            return festivalCopy("山河炽红与金辉 · 会话页与我的页", "Vermilion and golden light · Chats and Me", "Красное и золотое сияние · Чаты и профиль")
        case .doubleNinth:
            return festivalCopy("秋山晚照与暖褐 · 会话页与我的页", "Autumn light and warm brown · Chats and Me", "Осенний свет · Чаты и профиль")
        case .winter:
            return festivalCopy(
                "石墨夜雪与月光银辉 · 主页和聊天页",
                "Moonlit snowfall on a graphite night · Main pages and Chats",
                "Лунный снег на графитовой ночи · Главные экраны и чаты"
            )
        case .christmas:
            return festivalCopy("夜雪与香槟金 · 会话页与我的页", "Night snow and champagne gold · Chats and Me", "Ночной снег и шампань · Чаты и профиль")
        }
    }

    var previewSymbol: String {
        switch self {
        case .newYear:
            return "sparkles"
        case .springFestival:
            return "flame.fill"
        case .lanternFestival:
            return "sun.max.fill"
        case .valentine:
            return "heart.fill"
        case .womenDay:
            return "camera.macro"
        case .qingming:
            return "cloud.rain.fill"
        case .laborDay:
            return "sunrise.fill"
        case .childrenDay:
            return "bubble.left.and.bubble.right.fill"
        case .dragonBoat:
            return "water.waves"
        case .qixi:
            return "star.fill"
        case .midAutumn:
            return "moon.stars.fill"
        case .nationalDay:
            return "flag.fill"
        case .doubleNinth:
            return "leaf.fill"
        case .winter:
            return "snowflake"
        case .christmas:
            return "snowflake"
        }
    }
}

struct FestivalOccasion: Identifiable, Equatable {
    let kind: FestivalKind
    let year: Int
    let dayIndex: Int
    let isEve: Bool
    let dateText: String

    var id: String {
        "\(kind.rawValue)-\(year)-\(dayIndex)-\(isEve ? "eve" : "day")"
    }

    static func managementPreview(
        for kind: FestivalKind,
        now: Date = Date()
    ) -> FestivalOccasion {
        let year = Calendar(identifier: .gregorian)
            .component(.year, from: now)
        return FestivalOccasion(
            kind: kind,
            year: year,
            dayIndex: kind == .christmas ? 1 : 0,
            isEve: false,
            dateText: festivalCopy(
                "管理预览",
                "Admin preview",
                "Просмотр"
            )
        )
    }

    var theme: FestivalTheme {
        FestivalTheme.theme(for: kind)
    }

    var badge: String {
        if kind == .winter {
            return festivalCopy(
                "冬日限定",
                "Winter season",
                "Зимний сезон"
            )
        }
        if isEve {
            return festivalCopy("今晚限定", "Tonight only", "Только сегодня")
        }
        return festivalCopy("节日限定", "Festival edition", "Праздничная тема")
    }

    var title: String {
        switch kind {
        case .newYear:
            return isEve
                ? festivalCopy("跨年快乐", "Happy New Year's Eve", "С Новым годом!")
                : festivalCopy("元旦快乐", "Happy New Year", "С Новым годом!")
        case .springFestival:
            return isEve
                ? festivalCopy("除夕快乐", "Happy Lunar New Year's Eve", "Счастья в канун Нового года")
                : festivalCopy("新春快乐", "Happy Spring Festival", "С Праздником весны")
        case .lanternFestival:
            return festivalCopy("元宵喜乐", "Happy Lantern Festival", "С Праздником фонарей")
        case .valentine:
            return festivalCopy("情人节快乐", "Happy Valentine's Day", "С Днём святого Валентина")
        case .womenDay:
            return festivalCopy("节日快乐", "Happy Women's Day", "С 8 Марта")
        case .qingming:
            return festivalCopy("清明安康", "Peace for Qingming", "Светлой памяти")
        case .laborDay:
            return festivalCopy("劳动节快乐", "Happy Workers' Day", "С Праздником труда")
        case .childrenDay:
            return festivalCopy("儿童节快乐", "Happy Children's Day", "С Днём защиты детей")
        case .dragonBoat:
            return festivalCopy("端午安康", "Peace for Dragon Boat", "С праздником Дуаньу")
        case .qixi:
            return festivalCopy("七夕快乐", "Happy Qixi", "С праздником Циси")
        case .midAutumn:
            return festivalCopy("中秋快乐", "Happy Mid-Autumn", "С Праздником середины осени")
        case .nationalDay:
            return festivalCopy("国庆快乐", "Happy National Day", "С Днём образования КНР")
        case .doubleNinth:
            return festivalCopy("重阳安康", "Peace for Double Ninth", "С праздником Чунъян")
        case .winter:
            return festivalCopy("冬日安暖", "A Quiet Winter", "Тёплой зимы")
        case .christmas:
            return isEve
                ? festivalCopy("平安夜快乐", "Merry Christmas Eve", "С Рождественским сочельником")
                : festivalCopy("圣诞快乐", "Merry Christmas", "С Рождеством")
        }
    }

    var message: String {
        switch kind {
        case .newYear:
            return festivalCopy(
                "愿新岁红火，所行皆坦途",
                "May the new year glow red and gold on every road ahead.",
                "Пусть новый год сияет красным и золотом на каждом пути."
            )
        case .springFestival:
            return festivalCopy(
                "愿岁岁常欢愉，年年皆胜意",
                "Warmth, reunion and every good wish for the year ahead.",
                "Пусть каждый год будет тёплым, радостным и счастливым."
            )
        case .lanternFestival:
            return festivalCopy(
                "月圆人圆，灯火可亲",
                "May the full moon bring everyone you love together.",
                "Пусть полная луна соберёт рядом всех близких."
            )
        case .valentine:
            return festivalCopy(
                "愿喜欢与偏爱都如期而至",
                "May affection and devotion always arrive on time.",
                "Пусть любовь и нежность всегда приходят вовремя."
            )
        case .womenDay:
            return festivalCopy(
                "愿你自在生长，永远被温柔以待",
                "May you grow freely and always be treated with tenderness.",
                "Пусть вы растёте свободно и всегда будете окружены заботой."
            )
        case .qingming:
            return festivalCopy(
                "春和景明，记得思念也记得向前",
                "In the clear spring light, remember with love and keep moving forward.",
                "Светлая память и спокойная весна."
            )
        case .laborDay:
            return festivalCopy(
                "认真生活的人，都值得被世界温柔以待",
                "Everyone who lives earnestly deserves a gentler world.",
                "Каждый, кто честно живёт, достоин заботы мира."
            )
        case .childrenDay:
            return festivalCopy(
                "愿童心未泯，快乐不设期限",
                "May your curiosity stay young and happiness never expire.",
                "Пусть детская радость и любопытство останутся с вами."
            )
        case .dragonBoat:
            return festivalCopy(
                "粽香纳福，顺遂平安",
                "May the fragrance of the season bring peace and good fortune.",
                "Пусть праздник принесёт покой и благополучие."
            )
        case .qixi:
            return festivalCopy(
                "银河迢迢，愿有情人终成眷属",
                "Across the Milky Way, may every true love find its way home.",
                "Пусть настоящая любовь найдёт дорогу друг к другу."
            )
        case .midAutumn:
            return festivalCopy(
                "月满人间，愿团圆如约而至",
                "May the full moon find everyone safely gathered home.",
                "Пусть полнолуние приведёт всех близких домой."
            )
        case .nationalDay:
            return festivalCopy(
                "愿山河锦绣，家国皆安",
                "Wishing the land beauty and every home peace.",
                "Мира каждому дому и красоты родной земле."
            )
        case .doubleNinth:
            return festivalCopy(
                "岁岁重阳，久久安康",
                "May every autumn bring lasting health and peace.",
                "Пусть каждая осень приносит здоровье и долголетие."
            )
        case .winter:
            return festivalCopy(
                "愿这一整个冬天，冷有光，暖有归处",
                "May the whole winter hold soft light and a warm place to return to.",
                "Пусть вся зима дарит мягкий свет и тёплый дом."
            )
        case .christmas:
            return festivalCopy(
                "愿平安喜乐，温暖常伴",
                "May peace, joy and warmth stay close through the season.",
                "Пусть мир, радость и тепло будут рядом."
            )
        }
    }
}

enum FestivalAtmosphereMood {
    case fireworks
    case lanterns
    case skyLanterns
    case petals
    case blossoms
    case rain
    case sunrise
    case bubbles
    case water
    case stars
    case moon
    case autumn
    case winter
    case snow
}

struct FestivalTheme {
    let kind: FestivalKind
    let canvasLight: UInt32
    let canvasDark: UInt32
    let rowLight: UInt32
    let rowDark: UInt32
    let cardLight: UInt32
    let cardDark: UInt32
    let headerLightA: UInt32
    let headerLightB: UInt32
    let headerDarkA: UInt32
    let headerDarkB: UInt32
    let washLightA: UInt32
    let washLightB: UInt32
    let washLightC: UInt32
    let washDarkA: UInt32
    let washDarkB: UInt32
    let washDarkC: UInt32
    let accentLight: UInt32
    let accentDark: UInt32
    let secondaryLight: UInt32
    let secondaryDark: UInt32
    let mood: FestivalAtmosphereMood

    func canvas(dark: Bool) -> Color {
        Color(hex: dark ? canvasDark : canvasLight)
    }

    func rowSurface(dark: Bool) -> Color {
        Color(hex: dark ? rowDark : rowLight)
    }

    func cardSurface(dark: Bool) -> Color {
        Color(hex: dark ? cardDark : cardLight)
    }

    func accent(dark: Bool) -> Color {
        Color(hex: dark ? accentDark : accentLight)
    }

    func secondary(dark: Bool) -> Color {
        Color(hex: dark ? secondaryDark : secondaryLight)
    }

    func conversationTitle(dark: Bool) -> Color {
        switch kind {
        case .newYear:
            return Color(hex: dark ? 0xFFF6F2 : 0x271314)
        case .valentine:
            return Color(hex: dark ? 0xFCF7F9 : 0x21171B)
        case .christmas:
            return Color(hex: dark ? 0xF5FAF7 : 0x17201B)
        case .winter:
            return Color(hex: dark ? 0xF4F4F5 : 0x1B1C20)
        default:
            return C.label
        }
    }

    func conversationPreview(dark: Bool) -> Color {
        switch kind {
        case .newYear:
            return Color(hex: dark ? 0xF1B6AE : 0x82443F)
        case .valentine:
            return Color(hex: dark ? 0xD4B0BC : 0x86596A)
        case .christmas:
            return Color(hex: dark ? 0xAEC8BC : 0x5D7067)
        case .winter:
            return Color(hex: dark ? 0xB8BABF : 0x555860)
        default:
            return C.subLabel
        }
    }

    func conversationTime(dark: Bool) -> Color {
        switch kind {
        case .newYear:
            return Color(hex: dark ? 0xCD9992 : 0x93635C)
        case .valentine:
            return Color(hex: dark ? 0xA47C89 : 0x875E6D)
        case .christmas:
            return Color(hex: dark ? 0x789287 : 0x66786F)
        case .winter:
            return Color(hex: dark ? 0x8D8F95 : 0x6D7077)
        default:
            return C.time
        }
    }

    func conversationDivider(dark: Bool) -> Color {
        switch kind {
        case .newYear:
            return Color(hex: dark ? 0x412426 : 0xF0D4CE)
        case .valentine:
            return Color(hex: dark ? 0x34262C : 0xF0DDE4)
        case .christmas:
            return Color(hex: dark ? 0x26372F : 0xE0EBE4)
        case .winter:
            return Color(hex: dark ? 0x303136 : 0xD4D6DA)
        default:
            return C.hairline
        }
    }

    func headerGradient(dark: Bool) -> LinearGradient {
        LinearGradient(
            colors: [
                Color(hex: dark ? headerDarkA : headerLightA),
                Color(hex: dark ? headerDarkB : headerLightB)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    func atmosphereColors(dark: Bool) -> [Color] {
        if dark {
            return [
                Color(hex: washDarkA),
                Color(hex: washDarkB),
                Color(hex: washDarkC)
            ]
        }
        return [
            Color(hex: washLightA),
            Color(hex: washLightB),
            Color(hex: washLightC)
        ]
    }

    static func theme(for kind: FestivalKind) -> FestivalTheme {
        switch kind {
        case .newYear:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xFFF1EF, canvasDark: 0x170C0D,
                rowLight: 0xFFF8F6, rowDark: 0x1D1011,
                cardLight: 0xFFFFFF, cardDark: 0x241416,
                headerLightA: 0xF7C8BF, headerLightB: 0xFFF1EC,
                headerDarkA: 0x3A1718, headerDarkB: 0x170C0D,
                washLightA: 0xFFB3A5, washLightB: 0xE44A3F,
                washLightC: 0xB6232C,
                washDarkA: 0x5A1F21, washDarkB: 0x321519,
                washDarkC: 0x170C0D,
                accentLight: 0xB3262B, accentDark: 0xFF7D72,
                secondaryLight: 0xD39A3D, secondaryDark: 0xF1C56B,
                mood: .fireworks
            )
        case .springFestival:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xFFF5F0, canvasDark: 0x171111,
                rowLight: 0xFFF9F5, rowDark: 0x1B1515,
                cardLight: 0xFFFFFF, cardDark: 0x201818,
                headerLightA: 0xFFD5C7, headerLightB: 0xFFF2EB,
                headerDarkA: 0x2E1818, headerDarkB: 0x171111,
                washLightA: 0xFFD0BF, washLightB: 0xE84C44,
                washLightC: 0xE8B85A,
                washDarkA: 0x471D20, washDarkB: 0x241617,
                washDarkC: 0x171111,
                accentLight: 0xB82B2B, accentDark: 0xFF857C,
                secondaryLight: 0xC28B2C, secondaryDark: 0xF0C66B,
                mood: .lanterns
            )
        case .lanternFestival:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xFFF8E8, canvasDark: 0x17130F,
                rowLight: 0xFFFCF4, rowDark: 0x1B1611,
                cardLight: 0xFFFFFF, cardDark: 0x201A14,
                headerLightA: 0xFFE7AE, headerLightB: 0xFFF9E9,
                headerDarkA: 0x2C1D11, headerDarkB: 0x17130F,
                washLightA: 0xFFD37E, washLightB: 0xF59D36,
                washLightC: 0xA26E72,
                washDarkA: 0x352414, washDarkB: 0x201812,
                washDarkC: 0x17130F,
                accentLight: 0xB75A20, accentDark: 0xFFB85C,
                secondaryLight: 0xC18A2B, secondaryDark: 0xF2CD85,
                mood: .skyLanterns
            )
        case .valentine:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xFFF4F7, canvasDark: 0x171114,
                rowLight: 0xFFFAFB, rowDark: 0x1B1417,
                cardLight: 0xFFFFFF, cardDark: 0x20191D,
                headerLightA: 0xFBD6E1, headerLightB: 0xFFF0F4,
                headerDarkA: 0x26171E, headerDarkB: 0x171114,
                washLightA: 0xFFC3D8, washLightB: 0xFF6E91,
                washLightC: 0xDA8EAA,
                washDarkA: 0x321B26, washDarkB: 0x24151B,
                washDarkC: 0x171114,
                accentLight: 0xB83C62, accentDark: 0xFF87A8,
                secondaryLight: 0xC46C86, secondaryDark: 0xFFB2C6,
                mood: .petals
            )
        case .womenDay:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xFFF7F8, canvasDark: 0x151217,
                rowLight: 0xFFFBFB, rowDark: 0x19151B,
                cardLight: 0xFFFFFF, cardDark: 0x1D181F,
                headerLightA: 0xF4DDF3, headerLightB: 0xFFF9FC,
                headerDarkA: 0x23182B, headerDarkB: 0x151217,
                washLightA: 0xE3C6F7, washLightB: 0xF7B6C8,
                washLightC: 0xD4C7FF,
                washDarkA: 0x281D33, washDarkB: 0x1D1726,
                washDarkC: 0x151217,
                accentLight: 0x8E4C8C, accentDark: 0xE3B5FF,
                secondaryLight: 0xB06B9E, secondaryDark: 0xF2C3E9,
                mood: .blossoms
            )
        case .qingming:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xF2F8F5, canvasDark: 0x101613,
                rowLight: 0xF8FBF9, rowDark: 0x141B17,
                cardLight: 0xFFFFFF, cardDark: 0x1A211C,
                headerLightA: 0xD9EDE2, headerLightB: 0xF4FAF7,
                headerDarkA: 0x16251D, headerDarkB: 0x101613,
                washLightA: 0xCDE6DC, washLightB: 0x9BC4B2,
                washLightC: 0xE5F2EC,
                washDarkA: 0x1B3026, washDarkB: 0x14221A,
                washDarkC: 0x101613,
                accentLight: 0x2E7D63, accentDark: 0x89D7B8,
                secondaryLight: 0x6A9584, secondaryDark: 0xB2D7C7,
                mood: .rain
            )
        case .laborDay:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xF2F7FF, canvasDark: 0x0F1319,
                rowLight: 0xF8FBFF, rowDark: 0x131922,
                cardLight: 0xFFFFFF, cardDark: 0x19202A,
                headerLightA: 0xCFE5FF, headerLightB: 0xF4F9FF,
                headerDarkA: 0x141E2D, headerDarkB: 0x0F1319,
                washLightA: 0xB8DAFF, washLightB: 0xF5D48D,
                washLightC: 0x8BBDEB,
                washDarkA: 0x1B2C40, washDarkB: 0x142133,
                washDarkC: 0x0F1319,
                accentLight: 0x2869B8, accentDark: 0x86C5FF,
                secondaryLight: 0xB07C28, secondaryDark: 0xF1C979,
                mood: .sunrise
            )
        case .childrenDay:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xF2FAFF, canvasDark: 0x10161B,
                rowLight: 0xF8FCFF, rowDark: 0x141B20,
                cardLight: 0xFFFFFF, cardDark: 0x1A2229,
                headerLightA: 0xCFF1FF, headerLightB: 0xF7FDFF,
                headerDarkA: 0x15242E, headerDarkB: 0x10161B,
                washLightA: 0xA1E1FF, washLightB: 0xFFD46E,
                washLightC: 0xFF99C8,
                washDarkA: 0x1A303B, washDarkB: 0x17232B,
                washDarkC: 0x10161B,
                accentLight: 0x2678B8, accentDark: 0x79D3FF,
                secondaryLight: 0xD08027, secondaryDark: 0xFFD580,
                mood: .bubbles
            )
        case .dragonBoat:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xF1F8F2, canvasDark: 0x101713,
                rowLight: 0xF8FBF8, rowDark: 0x141D17,
                cardLight: 0xFFFFFF, cardDark: 0x1A231D,
                headerLightA: 0xCFE9D2, headerLightB: 0xF3FAF3,
                headerDarkA: 0x16261B, headerDarkB: 0x101713,
                washLightA: 0xA5DDC0, washLightB: 0x5CB78B,
                washLightC: 0xE3C57D,
                washDarkA: 0x1C3425, washDarkB: 0x15251B,
                washDarkC: 0x101713,
                accentLight: 0x2A7A53, accentDark: 0x82D8A9,
                secondaryLight: 0xA2742B, secondaryDark: 0xE4BE7A,
                mood: .water
            )
        case .qixi:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xF5F5FF, canvasDark: 0x0F1020,
                rowLight: 0xFAF9FF, rowDark: 0x14152B,
                cardLight: 0xFFFFFF, cardDark: 0x1C1D35,
                headerLightA: 0xD8D9FF, headerLightB: 0xF5F4FF,
                headerDarkA: 0x161831, headerDarkB: 0x0F1020,
                washLightA: 0xBFC4FF, washLightB: 0xF5A6D4,
                washLightC: 0x8A79E8,
                washDarkA: 0x20234A, washDarkB: 0x181A37,
                washDarkC: 0x0F1020,
                accentLight: 0x5B55B5, accentDark: 0xC5BDFF,
                secondaryLight: 0xC26A9D, secondaryDark: 0xF6B5D5,
                mood: .stars
            )
        case .midAutumn:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xFFF9EC, canvasDark: 0x11152B,
                rowLight: 0xFFFBF4, rowDark: 0x151A31,
                cardLight: 0xFFFFFF, cardDark: 0x1B2039,
                headerLightA: 0xFCE6B8, headerLightB: 0xFFF9E7,
                headerDarkA: 0x1B2445, headerDarkB: 0x11152B,
                washLightA: 0xFFE09B, washLightB: 0xF4B75F,
                washLightC: 0x7C8FD0,
                washDarkA: 0x28365F, washDarkB: 0x1B2545,
                washDarkC: 0x11152B,
                accentLight: 0x9A6422, accentDark: 0xF4C978,
                secondaryLight: 0x5E79B9, secondaryDark: 0xAFC1F0,
                mood: .moon
            )
        case .nationalDay:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xFFF4EF, canvasDark: 0x171112,
                rowLight: 0xFFF9F6, rowDark: 0x1B1517,
                cardLight: 0xFFFFFF, cardDark: 0x211A1B,
                headerLightA: 0xFFD8CC, headerLightB: 0xFFF4EE,
                headerDarkA: 0x2A1718, headerDarkB: 0x171112,
                washLightA: 0xFFD0B7, washLightB: 0xF04C3E,
                washLightC: 0xE8B45A,
                washDarkA: 0x3A1B19, washDarkB: 0x241516,
                washDarkC: 0x171112,
                accentLight: 0xB82F29, accentDark: 0xFF7D72,
                secondaryLight: 0xB58126, secondaryDark: 0xF1C66F,
                mood: .lanterns
            )
        case .doubleNinth:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xFFF8EB, canvasDark: 0x15130F,
                rowLight: 0xFFFBF5, rowDark: 0x191711,
                cardLight: 0xFFFFFF, cardDark: 0x1E1B14,
                headerLightA: 0xF8DEA6, headerLightB: 0xFFF8E9,
                headerDarkA: 0x241D12, headerDarkB: 0x15130F,
                washLightA: 0xEFC983, washLightB: 0xD88A3D,
                washLightC: 0x9FB765,
                washDarkA: 0x2D2415, washDarkB: 0x211A11,
                washDarkC: 0x15130F,
                accentLight: 0x9B6424, accentDark: 0xE8BC78,
                secondaryLight: 0x8B7B36, secondaryDark: 0xC9C178,
                mood: .autumn
            )
        case .winter:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xF3F3F4, canvasDark: 0x0B0C0E,
                rowLight: 0xFFFFFF, rowDark: 0x131416,
                cardLight: 0xFFFFFF, cardDark: 0x17181B,
                headerLightA: 0xE3E4E7, headerLightB: 0xF7F7F8,
                headerDarkA: 0x23252A, headerDarkB: 0x0B0C0E,
                washLightA: 0xE7E8EB, washLightB: 0xCED0D5,
                washLightC: 0xF7F7F8,
                washDarkA: 0x2C2E34, washDarkB: 0x1A1B1F,
                washDarkC: 0x0B0C0E,
                accentLight: 0x5F6168, accentDark: 0xE2E4E7,
                secondaryLight: 0x777A82, secondaryDark: 0x92959C,
                mood: .winter
            )
        case .christmas:
            return FestivalTheme(
                kind: kind,
                canvasLight: 0xF4FAF6, canvasDark: 0x0F1613,
                rowLight: 0xF9FCF9, rowDark: 0x121B17,
                cardLight: 0xFFFFFF, cardDark: 0x18221D,
                headerLightA: 0xD7EEDD, headerLightB: 0xF5FBF7,
                headerDarkA: 0x14251D, headerDarkB: 0x0F1613,
                washLightA: 0xBFE3CA, washLightB: 0x88C9A1,
                washLightC: 0xD95858,
                washDarkA: 0x193328, washDarkB: 0x13241C,
                washDarkC: 0x0F1613,
                accentLight: 0xA62F37, accentDark: 0xFF7D83,
                secondaryLight: 0x287554, secondaryDark: 0x8BD4AE,
                mood: .snow
            )
        }
    }
}

enum FestivalCalendar {
    static func occasion(on raw: Date = Date()) -> FestivalOccasion? {
        var greg = Calendar(identifier: .gregorian)
        greg.timeZone = .current
        var lunar = Calendar(identifier: .chinese)
        lunar.timeZone = .current
        return occasion(
            on: raw,
            gregorian: greg,
            chinese: lunar
        )
    }

    static func occasion(
        on raw: Date,
        gregorian: Calendar,
        chinese: Calendar
    ) -> FestivalOccasion? {
        let parts = gregorian.dateComponents(
            [.year, .month, .day],
            from: raw
        )
        guard let year = parts.year,
              let month = parts.month,
              let day = parts.day else { return nil }
        let lunarParts = lunarDate(
            from: raw,
            calendar: chinese
        )
        let lunarMonth = lunarParts.month
        let lunarDay = lunarParts.day
        let leap = lunarParts.isLeap
        let tomorrow = gregorian.date(
            byAdding: .day,
            value: 1,
            to: raw
        )
        let nextLunar = tomorrow.map {
            lunarDate(from: $0, calendar: chinese)
        } ?? (month: 0, day: 0, isLeap: false)
        let dateText = String(
            format: "%04d.%02d.%02d",
            year,
            month,
            day
        )

        func moment(
            _ kind: FestivalKind,
            festivalYear: Int = year,
            dayIndex: Int = 0,
            isEve: Bool = false
        ) -> FestivalOccasion {
            FestivalOccasion(
                kind: kind,
                year: festivalYear,
                dayIndex: dayIndex,
                isEve: isEve,
                dateText: dateText
            )
        }

        if month == 12, day == 31 {
            return moment(
                .newYear,
                festivalYear: year + 1,
                isEve: true
            )
        }
        if month == 1, day == 1 {
            return moment(.newYear, dayIndex: 1)
        }
        if !leap,
           nextLunar.month == 1,
           nextLunar.day == 1,
           !nextLunar.isLeap {
            return moment(.springFestival, isEve: true)
        }
        if !leap, lunarMonth == 1, (1...7).contains(lunarDay) {
            return moment(
                .springFestival,
                dayIndex: lunarDay - 1
            )
        }
        if !leap, lunarMonth == 1, lunarDay == 15 {
            return moment(.lanternFestival)
        }
        if !leap, lunarMonth == 5, lunarDay == 5 {
            return moment(.dragonBoat)
        }
        if !leap, lunarMonth == 7, lunarDay == 7 {
            return moment(.qixi)
        }
        if !leap, lunarMonth == 8, lunarDay == 15 {
            return moment(.midAutumn)
        }
        if !leap, lunarMonth == 9, lunarDay == 9 {
            return moment(.doubleNinth)
        }
        if month == 2, day == 14 {
            return moment(.valentine)
        }
        if month == 3, day == 8 {
            return moment(.womenDay)
        }
        if month == 4, day == 4 || day == 5 {
            return moment(.qingming)
        }
        if month == 5, (1...5).contains(day) {
            return moment(.laborDay, dayIndex: day - 1)
        }
        if month == 6, day == 1 {
            return moment(.childrenDay)
        }
        if month == 10, (1...7).contains(day) {
            return moment(.nationalDay, dayIndex: day - 1)
        }
        if month == 12, (24...26).contains(day) {
            return moment(
                .christmas,
                dayIndex: day - 24,
                isEve: day == 24
            )
        }
        if month == 12 || month == 1 || month == 2 {
            return moment(
                .winter,
                festivalYear: month <= 2 ? year - 1 : year
            )
        }
        return nil
    }

    private static func lunarDate(
        from date: Date,
        calendar: Calendar
    ) -> (month: Int, day: Int, isLeap: Bool) {
        if #available(iOS 17.0, *) {
            let parts = calendar.dateComponents(
                [.month, .day, .isLeapMonth],
                from: date
            )
            return (
                month: parts.month ?? 0,
                day: parts.day ?? 0,
                isLeap: parts.isLeapMonth == true
            )
        }
        let parts = calendar.dateComponents([.month, .day], from: date)
        return (
            month: parts.month ?? 0,
            day: parts.day ?? 0,
            isLeap: false
        )
    }
}

final class FestivalCenter: ObservableObject {
    static let shared = FestivalCenter()

    @Published private(set) var current: FestivalOccasion?
    @Published private(set) var previewKind: FestivalKind?
    @Published private(set) var winterThemeEnabled = true

    private let seenKey = "chris.festival.seen.v1"
    private var timeObservers: [NSObjectProtocol] = []

    init(now: Date = Date()) {
        current = FestivalCalendar.occasion(on: now)
        let center = NotificationCenter.default
        let refreshNames: [Notification.Name] = [
            UIApplication.significantTimeChangeNotification,
            Notification.Name.NSCalendarDayChanged
        ]
        timeObservers = refreshNames.map { name in
            center.addObserver(
                forName: name,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                self?.refresh()
            }
        }
    }

    func refresh(now: Date = Date()) {
        if let previewKind {
            let preview = FestivalOccasion.managementPreview(
                for: previewKind,
                now: now
            )
            if preview != current {
                current = preview
            }
            return
        }
        let next = FestivalCalendar.occasion(on: now)
            .flatMap { occasion in
                occasion.kind == .winter && !winterThemeEnabled
                    ? nil
                    : occasion
            }
        guard next != current else { return }
        current = next
    }

    func restorePreview(
        accountID: String,
        allowed: Bool
    ) {
        let account = accountID.isEmpty ? "guest" : accountID
        let winterKey = winterThemeKey(accountID: account)
        let storedWinterEnabled = UserDefaults.standard.object(
            forKey: winterKey
        ) == nil
            ? true
            : UserDefaults.standard.bool(forKey: winterKey)
        if winterThemeEnabled != storedWinterEnabled {
            winterThemeEnabled = storedWinterEnabled
        }
        guard allowed, !accountID.isEmpty else {
            if previewKind != nil {
                previewKind = nil
            }
            current = nil
            refresh()
            return
        }
        let raw = UserDefaults.standard.string(
            forKey: previewKey(accountID: accountID)
        )
        let next = raw.flatMap(FestivalKind.init(rawValue:))
        if next == nil, previewKind == nil {
            current = nil
            refresh()
            return
        }
        guard next != previewKind else { return }
        previewKind = next
        current = next.map {
            FestivalOccasion.managementPreview(for: $0)
        }
        if previewKind == nil {
            current = nil
            refresh()
        }
    }

    func activatePreview(
        _ kind: FestivalKind?,
        accountID: String
    ) {
        guard !accountID.isEmpty else { return }
        let key = previewKey(accountID: accountID)
        if let kind {
            UserDefaults.standard.set(kind.rawValue, forKey: key)
            previewKind = kind
            current = FestivalOccasion.managementPreview(for: kind)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
            previewKind = nil
            refresh()
        }
    }

    func setWinterThemeEnabled(
        _ enabled: Bool,
        accountID: String
    ) {
        let account = accountID.isEmpty ? "guest" : accountID
        UserDefaults.standard.set(
            enabled,
            forKey: winterThemeKey(accountID: account)
        )
        guard winterThemeEnabled != enabled else { return }
        winterThemeEnabled = enabled
        refresh()
    }

    func claimGreeting(accountID: String) -> FestivalOccasion? {
        guard previewKind == nil, let current else { return nil }
        let account = accountID.isEmpty ? "guest" : accountID
        let item = account + "|" + current.id
        var seen = Set(
            UserDefaults.standard.stringArray(
                forKey: seenKey
            ) ?? []
        )
        guard seen.insert(item).inserted else { return nil }
        UserDefaults.standard.set(
            Array(seen.suffix(160)),
            forKey: seenKey
        )
        return current
    }

    private func previewKey(accountID: String) -> String {
        "chris.festival.preview." + accountID
    }

    private func winterThemeKey(accountID: String) -> String {
        "chris.festival.winter.enabled." + accountID
    }
}

struct FestivalWinterThemeToggle: View {
    @EnvironmentObject private var app: AppState
    @StateObject private var festival = FestivalCenter.shared

    var body: some View {
        Toggle(isOn: Binding(
            get: { festival.winterThemeEnabled },
            set: { enabled in
                guard enabled != festival.winterThemeEnabled else {
                    return
                }
                SystemHaptics.selection()
                festival.setWinterThemeEnabled(
                    enabled,
                    accountID: app.me?.id ?? "guest"
                )
                app.show(
                    enabled
                        ? Tr("冬日主题已开启")
                        : Tr("冬日主题已关闭")
                )
            }
        )) {
            Label(
                Tr("冬日飘雪主题"),
                systemImage: "snowflake"
            )
        }
        .accessibilityHint(
            Tr("关闭后恢复系统外观，不再显示冬季背景和飘雪")
        )
    }
}

enum FestivalSurfaceMode {
    case conversation
    case me
    case card
}

private struct FestivalAtmosphereBase: View {
    let theme: FestivalTheme
    let dark: Bool
    var includeWinterScene = false

    var body: some View {
        GeometryReader { proxy in
            let extent = max(proxy.size.width, proxy.size.height)
            ZStack {
                LinearGradient(
                    colors: theme.atmosphereColors(dark: dark),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                if theme.kind == .winter && !dark {
                    // Daytime winter is pearl frost, not a washed-out night
                    // palette: clean white light, silver mid-tones and a
                    // restrained graphite foundation.
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.92),
                            Color(hex: 0xE2E4E8).opacity(0.46),
                            .clear
                        ],
                        center: .topTrailing,
                        startRadius: 0,
                        endRadius: extent * 0.72
                    )

                    RadialGradient(
                        colors: [
                            Color(hex: 0xBFC2C8).opacity(0.20),
                            .clear
                        ],
                        center: .bottomLeading,
                        startRadius: 0,
                        endRadius: extent * 0.76
                    )

                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.46),
                            .clear,
                            Color(hex: 0x787B82).opacity(0.06)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                } else {
                    RadialGradient(
                        colors: [
                            theme.accent(dark: dark).opacity(
                                dark ? 0.30 : 0.24
                            ),
                            theme.accent(dark: dark).opacity(
                                dark ? 0.08 : 0.06
                            ),
                            .clear
                        ],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: extent * 0.78
                    )

                    RadialGradient(
                        colors: [
                            theme.secondary(dark: dark).opacity(
                                dark ? 0.26 : 0.20
                            ),
                            .clear
                        ],
                        center: .bottomTrailing,
                        startRadius: 0,
                        endRadius: extent * 0.72
                    )
                }

                LinearGradient(
                    colors: [
                        Color.white.opacity(dark ? 0.055 : 0.18),
                        .clear,
                        Color.black.opacity(dark ? 0.20 : 0.035)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                RadialGradient(
                    colors: [
                        .clear,
                        Color.black.opacity(dark ? 0.18 : 0.025)
                    ],
                    center: .center,
                    startRadius: extent * 0.18,
                    endRadius: extent * 0.78
                )

                if theme.kind == .winter {
                    FestivalWinterFrostTexture(dark: dark)
                    if includeWinterScene {
                        FestivalWinterKingdomArtwork(
                            dark: dark
                        )
                    }
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct FestivalWinterKingdomArtwork: View {
    let dark: Bool

    var body: some View {
        Canvas { context, size in
            let width = size.width
            let height = size.height

            // A restrained lunar field makes winter read as a clear, deep
            // night rather than a pale daytime snow illustration.
            for index in 0..<28 {
                let seed = CGFloat(index)
                let x = width * (
                    CGFloat((index * 43 + 11) % 97) / 97
                )
                let y = height * (
                    0.035 + CGFloat((index * 29 + 7) % 34) / 100
                )
                let twinkle = 0.72
                    + CGFloat((index * 7) % 4) * 0.08
                let radius = (0.46 + CGFloat(index % 4) * 0.16)
                    * twinkle
                context.fill(
                    Path(
                        ellipseIn: CGRect(
                            x: x - radius,
                            y: y - radius,
                            width: radius * 2,
                            height: radius * 2
                        )
                    ),
                    with: .color(
                        Color(hex: 0xF0F0F2).opacity(
                            dark
                                ? Double(0.40 * twinkle)
                                : Double(0.18 * twinkle)
                        )
                    )
                )
                if index.isMultiple(of: 7) {
                    let arm = radius * 2.8
                    var glint = Path()
                    glint.move(
                        to: CGPoint(x: x - arm, y: y)
                    )
                    glint.addLine(
                        to: CGPoint(x: x + arm, y: y)
                    )
                    glint.move(
                        to: CGPoint(x: x, y: y - arm)
                    )
                    glint.addLine(
                        to: CGPoint(x: x, y: y + arm)
                    )
                    context.stroke(
                        glint,
                        with: .color(
                        Color(hex: 0xF0F0F2).opacity(
                                dark ? 0.30 : 0.12
                            )
                        ),
                        lineWidth: 0.52
                    )
                }
            }

            let moonRadius = min(28, max(19, width * 0.056))
            let moonCenter = CGPoint(
                x: width * 0.82,
                y: height * 0.115
            )
            let moonRect = CGRect(
                x: moonCenter.x - moonRadius,
                y: moonCenter.y - moonRadius,
                width: moonRadius * 2,
                height: moonRadius * 2
            )
            context.fill(
                Path(
                    ellipseIn: moonRect.insetBy(
                        dx: -moonRadius * 3.8,
                        dy: -moonRadius * 3.8
                    )
                ),
                with: .radialGradient(
                    Gradient(colors: [
                        Color(hex: 0xDDDEE2)
                            .opacity(dark ? 0.22 : 0.12),
                        Color(hex: 0x6D6F76)
                            .opacity(dark ? 0.09 : 0.05),
                        .clear
                    ]),
                    center: moonCenter,
                    startRadius: moonRadius * 0.5,
                    endRadius: moonRadius * 4.8
                )
            )
            context.drawLayer { layer in
                layer.clip(to: Path(ellipseIn: moonRect))
                layer.fill(
                    Path(ellipseIn: moonRect),
                    with: .linearGradient(
                        Gradient(colors: [
                            Color(hex: 0xF7F7F8)
                                .opacity(dark ? 0.76 : 0.46),
                            Color(hex: 0xA4A7AE)
                                .opacity(dark ? 0.58 : 0.34)
                        ]),
                        startPoint: CGPoint(
                            x: moonRect.minX,
                            y: moonRect.minY
                        ),
                        endPoint: CGPoint(
                            x: moonRect.maxX,
                            y: moonRect.maxY
                        )
                    )
                )
                let shadeCenter = CGPoint(
                    x: moonCenter.x + moonRadius * 0.42,
                    y: moonCenter.y + moonRadius * 0.24
                )
                layer.fill(
                    Path(
                        ellipseIn: CGRect(
                            x: shadeCenter.x - moonRadius * 1.12,
                            y: shadeCenter.y - moonRadius * 1.12,
                            width: moonRadius * 2.24,
                            height: moonRadius * 2.24
                        )
                    ),
                    with: .radialGradient(
                        Gradient(colors: [
                            Color(hex: 0x0A0B0D)
                                .opacity(dark ? 0.50 : 0.22),
                            .clear
                        ]),
                        center: shadeCenter,
                        startRadius: 0,
                        endRadius: moonRadius * 1.28
                    )
                )
            }

            for band in 0..<3 {
                let y = height * (0.105 + CGFloat(band) * 0.035)
                var aurora = Path()
                aurora.move(
                    to: CGPoint(x: -width * 0.08, y: y)
                )
                aurora.addCurve(
                    to: CGPoint(
                        x: width * 0.54,
                        y: y + height * 0.035
                    ),
                    control1: CGPoint(
                        x: width * 0.16,
                        y: y - height * 0.07
                    ),
                    control2: CGPoint(
                        x: width * 0.34,
                        y: y + height * 0.08
                    )
                )
                aurora.addCurve(
                    to: CGPoint(
                        x: width * 1.08,
                        y: y - height * 0.01
                    ),
                    control1: CGPoint(
                        x: width * 0.72,
                        y: y - height * 0.07
                    ),
                    control2: CGPoint(
                        x: width * 0.90,
                        y: y + height * 0.045
                    )
                )
                context.stroke(
                    aurora,
                    with: .color(
                        Color(hex: dark ? 0xA9ABB1 : 0xFFFFFF)
                            .opacity(
                                dark
                                    ? 0.035
                                    : 0.15
                            )
                    ),
                    lineWidth: dark ? 18 : 24
                )
            }

            var farRidge = Path()
            farRidge.move(to: CGPoint(x: 0, y: height * 0.31))
            farRidge.addLine(
                to: CGPoint(x: width * 0.08, y: height * 0.20)
            )
            farRidge.addLine(
                to: CGPoint(x: width * 0.17, y: height * 0.27)
            )
            farRidge.addLine(
                to: CGPoint(x: width * 0.29, y: height * 0.145)
            )
            farRidge.addLine(
                to: CGPoint(x: width * 0.40, y: height * 0.255)
            )
            farRidge.addLine(
                to: CGPoint(x: width * 0.54, y: height * 0.18)
            )
            farRidge.addLine(
                to: CGPoint(x: width * 0.66, y: height * 0.285)
            )
            farRidge.addLine(
                to: CGPoint(x: width * 0.80, y: height * 0.16)
            )
            farRidge.addLine(
                to: CGPoint(x: width * 0.91, y: height * 0.255)
            )
            farRidge.addLine(
                to: CGPoint(x: width, y: height * 0.21)
            )
            farRidge.addLine(
                to: CGPoint(x: width, y: height * 0.36)
            )
            farRidge.addLine(
                to: CGPoint(x: 0, y: height * 0.36)
            )
            farRidge.closeSubpath()
            context.fill(
                farRidge,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: dark ? 0x858892 : 0xFFFFFF)
                            .opacity(dark ? 0.13 : 0.54),
                        Color(hex: dark ? 0x494C54 : 0xC8C9CE)
                            .opacity(dark ? 0.09 : 0.24)
                    ]),
                    startPoint: CGPoint(x: 0, y: height * 0.14),
                    endPoint: CGPoint(x: 0, y: height * 0.36)
                )
            )

            let baseY = height * 0.255
            let castleColor = Color(
                hex: dark ? 0xC8CACE : 0x6D7078
            )
            let castleOpacity = dark ? 0.16 : 0.17
            let centerX = width * 0.77
            context.fill(
                Path(
                    CGRect(
                        x: centerX - 15,
                        y: baseY - 54,
                        width: 30,
                        height: 54
                    )
                ),
                with: .color(castleColor.opacity(castleOpacity))
            )
            var crown = Path()
            crown.move(
                to: CGPoint(x: centerX - 20, y: baseY - 52)
            )
            crown.addLine(
                to: CGPoint(x: centerX, y: baseY - 82)
            )
            crown.addLine(
                to: CGPoint(x: centerX + 20, y: baseY - 52)
            )
            crown.closeSubpath()
            context.fill(
                crown,
                with: .color(
                    castleColor.opacity(castleOpacity + 0.03)
                )
            )

            for side in [-1.0, 1.0] {
                let towerX = centerX + CGFloat(side) * 28
                let towerHeight = CGFloat(side < 0 ? 38 : 44)
                context.fill(
                    Path(
                        CGRect(
                            x: towerX - 8,
                            y: baseY - towerHeight,
                            width: 16,
                            height: towerHeight
                        )
                    ),
                    with: .color(
                        castleColor.opacity(castleOpacity)
                    )
                )
                var roof = Path()
                roof.move(
                    to: CGPoint(
                        x: towerX - 11,
                        y: baseY - towerHeight + 2
                    )
                )
                roof.addLine(
                    to: CGPoint(
                        x: towerX,
                        y: baseY - towerHeight - 20
                    )
                )
                roof.addLine(
                    to: CGPoint(
                        x: towerX + 11,
                        y: baseY - towerHeight + 2
                    )
                )
                roof.closeSubpath()
                context.fill(
                    roof,
                    with: .color(
                        castleColor.opacity(
                            castleOpacity + 0.02
                        )
                    )
                )
            }

            let lightColor = Color(hex: 0xF4D7A5)
            for index in 0..<5 {
                let x = centerX
                    + CGFloat(index - 2) * 10
                let y = baseY
                    - CGFloat(18 + (index % 2) * 15)
                context.fill(
                    Path(
                        ellipseIn: CGRect(
                            x: x - 2.1,
                            y: y - 3.2,
                            width: 4.2,
                            height: 6.4
                        )
                    ),
                    with: .color(
                        lightColor.opacity(
                            dark ? 0.54 : 0.28
                        )
                    )
                )
            }

            var snowDrift = Path()
            snowDrift.move(
                to: CGPoint(x: 0, y: height)
            )
            snowDrift.addLine(
                to: CGPoint(x: 0, y: height * 0.91)
            )
            snowDrift.addCurve(
                to: CGPoint(
                    x: width * 0.52,
                    y: height * 0.94
                ),
                control1: CGPoint(
                    x: width * 0.16,
                    y: height * 0.84
                ),
                control2: CGPoint(
                    x: width * 0.34,
                    y: height * 0.97
                )
            )
            snowDrift.addCurve(
                to: CGPoint(
                    x: width,
                    y: height * 0.90
                ),
                control1: CGPoint(
                    x: width * 0.70,
                    y: height * 0.91
                ),
                control2: CGPoint(
                    x: width * 0.88,
                    y: height * 0.86
                )
            )
            snowDrift.addLine(
                to: CGPoint(x: width, y: height)
            )
            snowDrift.closeSubpath()
            context.fill(
                snowDrift,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: dark ? 0xD2D3D7 : 0xFFFFFF)
                            .opacity(dark ? 0.12 : 0.54),
                        Color(hex: dark ? 0x858892 : 0xDADBE0)
                            .opacity(dark ? 0.055 : 0.24)
                    ]),
                    startPoint: CGPoint(x: 0, y: height * 0.86),
                    endPoint: CGPoint(x: 0, y: height)
                )
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct FestivalWinterFrostTexture: View {
    let dark: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                RadialGradient(
                    colors: [
                        Color(hex: dark ? 0xE4E5E8 : 0xFFFFFF)
                            .opacity(dark ? 0.11 : 0.24),
                        Color(hex: dark ? 0x666970 : 0xA5A7AD)
                            .opacity(dark ? 0.06 : 0.07),
                        .clear
                    ],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: max(
                        proxy.size.width,
                        proxy.size.height
                    ) * 0.58
                )

                LinearGradient(
                    colors: [
                        Color.white.opacity(dark ? 0.025 : 0.24),
                        .clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: proxy.size.height * 0.34)
                .frame(
                    maxHeight: .infinity,
                    alignment: .top
                )

                LinearGradient(
                    colors: [
                        .clear,
                        Color(hex: dark ? 0x34363C : 0xB9BABF)
                            .opacity(dark ? 0.14 : 0.12)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: proxy.size.height * 0.28)
                .frame(
                    maxHeight: .infinity,
                    alignment: .bottom
                )

                Canvas { context, size in
                    for index in 0..<8 {
                        let fromLeft = index.isMultiple(of: 2)
                        let progress = CGFloat(
                            (index * 29 + 7) % 97
                        ) / 100
                        let edgeSpan = size.width * 0.34
                        let startX = fromLeft
                            ? edgeSpan * progress
                            : size.width - edgeSpan * progress
                        let startY = CGFloat(
                            (index * 13 + 3) % 28
                        ) - 4
                        let length = 15
                            + CGFloat((index * 7) % 23)
                        let direction: CGFloat = fromLeft ? 1 : -1
                        var filament = Path()
                        filament.move(
                            to: CGPoint(x: startX, y: startY)
                        )
                        filament.addCurve(
                            to: CGPoint(
                                x: startX
                                    + direction * length * 0.92,
                                y: startY + length
                            ),
                            control1: CGPoint(
                                x: startX
                                    + direction * length * 0.18,
                                y: startY + length * 0.34
                            ),
                            control2: CGPoint(
                                x: startX
                                    + direction * length * 0.68,
                                y: startY + length * 0.62
                            )
                        )
                        context.stroke(
                            filament,
                            with: .color(
                                Color.white.opacity(
                                    dark
                                        ? 0.045
                                        : 0.085
                                )
                            ),
                            lineWidth: index.isMultiple(of: 3)
                                ? 0.65
                                : 0.42
                        )
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct FestivalAtmosphereBackdrop: View {
    let theme: FestivalTheme
    var mode: FestivalSurfaceMode = .conversation
    var dark: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surfaceMotionActive) private var surfaceMotionActive

    private var animationsPaused: Bool {
        reduceMotion || !surfaceMotionActive
    }

    var body: some View {
        ZStack {
            FestivalAtmosphereBase(
                theme: theme,
                dark: dark,
                includeWinterScene: mode == .card
            )
            TimelineView(
                .animation(
                    minimumInterval: 1 / 15,
                    paused: animationsPaused
                )
            ) { timeline in
                Canvas { context, size in
                    let raw = timeline.date
                        .timeIntervalSinceReferenceDate
                    let phase = animationsPaused
                        ? CGFloat(0.38)
                        : CGFloat(
                            raw.truncatingRemainder(dividingBy: 18) / 18
                        )
                    drawMood(
                        &context,
                        size: size,
                        phase: phase
                    )
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawMood(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        switch theme.mood {
        case .fireworks:
            drawFireworks(&context, size: size, phase: phase)
        case .lanterns:
            drawLanterns(&context, size: size, phase: phase)
        case .skyLanterns:
            drawSkyLanterns(&context, size: size, phase: phase)
        case .petals:
            drawFloatingPetals(
                &context,
                size: size,
                phase: phase,
                colors: [
                    Color(hex: 0xFF7FA6),
                    Color(hex: 0xFFB4CC),
                    Color(hex: 0xFFD8E5)
                ]
            )
        case .blossoms:
            drawBlossoms(&context, size: size, phase: phase)
        case .rain:
            drawQingmingRain(&context, size: size, phase: phase)
        case .sunrise:
            drawSunrise(&context, size: size, phase: phase)
        case .bubbles:
            drawBubbles(&context, size: size, phase: phase)
        case .water:
            drawWaterRipples(&context, size: size, phase: phase)
        case .stars:
            drawStarryRiver(&context, size: size, phase: phase)
        case .moon:
            drawMidAutumnMoon(&context, size: size, phase: phase)
        case .autumn:
            drawAutumnLeaves(&context, size: size, phase: phase)
        case .winter:
            drawWinterSnow(&context, size: size, phase: phase)
        case .snow:
            drawSnow(&context, size: size, phase: phase)
        }
    }

    private func drawFireworks(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        let colors: [Color] = [
            Color(hex: 0xFFD36A),
            Color(hex: 0xFF5548),
            Color(hex: 0xE32932),
            Color(hex: 0xFFF2D0)
        ]
        let count = mode == .card ? 3 : 5
        for burst in 0..<count {
            let progress = (
                phase + CGFloat(burst) * 0.21
            ).truncatingRemainder(dividingBy: 1)
            guard progress < 0.80 else { continue }
            let xFactor: CGFloat
            switch burst {
            case 0: xFactor = 0.17
            case 1: xFactor = 0.42
            case 2: xFactor = 0.67
            case 3: xFactor = 0.84
            default: xFactor = 0.31
            }
            let yFactor: CGFloat
            switch burst {
            case 0: yFactor = 0.19
            case 1: yFactor = 0.27
            case 2: yFactor = 0.17
            case 3: yFactor = 0.28
            default: yFactor = 0.35
            }
            let center = CGPoint(
                x: size.width * xFactor,
                y: size.height * yFactor
            )
            let radius = min(size.width, size.height)
                * (0.035 + progress * 0.15)
            let alpha = 1 - progress
            drawGlow(
                &context,
                center: center,
                radius: radius * 0.56,
                color: colors[burst % colors.count].opacity(
                    Double(alpha * 0.42)
                )
            )
            context.stroke(
                Path(
                    ellipseIn: CGRect(
                        x: center.x - radius * 0.62,
                        y: center.y - radius * 0.62,
                        width: radius * 1.24,
                        height: radius * 1.24
                    )
                ),
                with: .color(
                    colors[(burst + 1) % colors.count]
                        .opacity(Double(alpha * 0.24))
                ),
                lineWidth: 0.75
            )
            for ray in 0..<16 {
                let angle = CGFloat(ray) / 16 * .pi * 2
                    + CGFloat(burst) * 0.29
                let inner = radius * (0.20 + CGFloat(ray % 3) * 0.025)
                let outer = radius
                var path = Path()
                path.move(to: CGPoint(
                    x: center.x + cos(angle) * inner,
                    y: center.y + sin(angle) * inner
                ))
                path.addLine(to: CGPoint(
                    x: center.x + cos(angle) * outer,
                    y: center.y + sin(angle) * outer
                ))
                context.stroke(
                    path,
                    with: .color(
                        colors[ray % colors.count].opacity(
                            Double(alpha * 0.82)
                        )
                    ),
                    lineWidth: ray.isMultiple(of: 4) ? 1.35 : 0.95
                )
            }
            context.fill(
                Path(
                    ellipseIn: CGRect(
                        x: center.x - 2.2,
                        y: center.y - 2.2,
                        width: 4.4,
                        height: 4.4
                    )
                ),
                with: .color(
                    Color(hex: 0xFFF5D4)
                        .opacity(Double(alpha * 0.82))
                )
            )
        }
    }

    private func drawLanterns(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        let count = mode == .conversation ? 3 : 5
        for index in 0..<count {
            let baseX = size.width * (
                0.12 + CGFloat(index) * (0.76 / CGFloat(max(1, count - 1)))
            )
            let swing = sin(phase * .pi * 2 + CGFloat(index) * 1.2)
                * 3
            let x = baseX + swing
            let drop = size.height * (
                0.17 + CGFloat(index % 2) * 0.055
            )
            let width = min(42, max(24, size.width * 0.075))
            let height = width * 1.26
            let rect = CGRect(
                x: x - width / 2,
                y: drop,
                width: width,
                height: height
            )
            var cord = Path()
            cord.move(to: CGPoint(x: x, y: -2))
            cord.addLine(to: CGPoint(x: x, y: rect.minY))
            context.stroke(
                cord,
                with: .color(Color.black.opacity(dark ? 0.48 : 0.24)),
                lineWidth: 0.8
            )
            drawGlow(
                &context,
                center: CGPoint(x: rect.midX, y: rect.midY),
                radius: width * 0.86,
                color: Color(hex: 0xFF5C3F).opacity(0.20)
            )
            let body = Path(
                roundedRect: rect,
                cornerRadius: width * 0.42
            )
            context.fill(
                body,
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: 0xFF8A5C),
                        Color(hex: 0xDB382B),
                        Color(hex: 0x99191C)
                    ]),
                    startPoint: CGPoint(x: rect.minX, y: rect.minY),
                    endPoint: CGPoint(x: rect.maxX, y: rect.maxY)
                )
            )
            for line in 1..<4 {
                let y = rect.minY + rect.height
                    * CGFloat(line) / 4
                var rib = Path()
                rib.move(to: CGPoint(x: rect.minX + 2, y: y))
                rib.addLine(to: CGPoint(x: rect.maxX - 2, y: y))
                context.stroke(
                    rib,
                    with: .color(Color.white.opacity(0.12)),
                    lineWidth: 0.55
                )
            }
            let cap = CGRect(
                x: rect.minX + width * 0.18,
                y: rect.minY - 3,
                width: width * 0.64,
                height: 5
            )
            context.fill(
                Path(roundedRect: cap, cornerRadius: 2),
                with: .color(Color(hex: 0xE6B95F))
            )
            let capBottom = cap.offsetBy(dx: 0, dy: rect.height + 1)
            context.fill(
                Path(roundedRect: capBottom, cornerRadius: 2),
                with: .color(Color(hex: 0xD7A54C))
            )
            var tassel = Path()
            tassel.move(to: CGPoint(
                x: rect.midX,
                y: capBottom.maxY
            ))
            tassel.addLine(to: CGPoint(
                x: rect.midX + swing * 0.35,
                y: min(size.height, capBottom.maxY + 28)
            ))
            context.stroke(
                tassel,
                with: .color(Color(hex: 0xE7B65C)
                    .opacity(dark ? 0.82 : 0.70)),
                lineWidth: 1.15
            )
        }
    }

    private func drawSkyLanterns(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        for index in 0..<6 {
            let rise = (
                phase + CGFloat(index) * 0.17
            ).truncatingRemainder(dividingBy: 1)
            let x = size.width * (
                0.12 + CGFloat((index * 37) % 82) / 100
            ) + sin(rise * .pi * 2 + CGFloat(index)) * 8
            let y = size.height * (1.08 - rise * 1.16)
            let rect = CGRect(
                x: x - 10,
                y: y - 13,
                width: 20,
                height: 27
            )
            drawGlow(
                &context,
                center: CGPoint(x: rect.midX, y: rect.midY),
                radius: 25,
                color: Color(hex: 0xFFA63D).opacity(0.26)
            )
            context.fill(
                Path(
                    roundedRect: rect,
                    cornerRadius: 5
                ),
                with: .linearGradient(
                    Gradient(colors: [
                        Color(hex: 0xFFF2B0),
                        Color(hex: 0xFFA23A),
                        Color(hex: 0xD96725)
                    ]),
                    startPoint: CGPoint(x: rect.midX, y: rect.minY),
                    endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                )
            )
            context.fill(
                Path(ellipseIn: CGRect(
                    x: rect.midX - 3,
                    y: rect.maxY - 2,
                    width: 6,
                    height: 4
                )),
                with: .color(Color(hex: 0xFFF6C8).opacity(0.86))
            )
        }
    }

    private func drawFloatingPetals(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat,
        colors: [Color]
    ) {
        let count = mode == .conversation ? 11 : 17
        for index in 0..<count {
            let seed = CGFloat(index)
            let fall = (
                phase * (0.72 + CGFloat(index % 3) * 0.07)
                    + seed * 0.137
            ).truncatingRemainder(dividingBy: 1)
            let x = size.width * (
                CGFloat((index * 41) % 97) / 97
            )
                + sin(fall * .pi * 2 + seed) * (8 + seed.truncatingRemainder(dividingBy: 7))
            let y = size.height * (-0.08 + fall * 1.16)
            let angle = fall * .pi * 2.4 + seed * 0.7
            let depth = 0.54 + CGFloat((index * 19) % 5) / 10
            let width: CGFloat = (
                4.8 + CGFloat(index % 4) * 1.35
            ) * depth
            let height: CGFloat = width * 0.68
            let tone = colors[index % colors.count]
            let alpha = 0.34 + depth * 0.34
            var petal = Path()
            petal.move(to: CGPoint(x: -width / 2, y: height * 0.08))
            petal.addCurve(
                to: CGPoint(x: width / 2, y: -height * 0.06),
                control1: CGPoint(
                    x: -width * 0.28,
                    y: -height * 0.68
                ),
                control2: CGPoint(
                    x: width * 0.34,
                    y: -height * 0.60
                )
            )
            petal.addCurve(
                to: CGPoint(x: -width / 2, y: height * 0.08),
                control1: CGPoint(
                    x: width * 0.28,
                    y: height * 0.56
                ),
                control2: CGPoint(
                    x: -width * 0.33,
                    y: height * 0.44
                )
            )
            context.drawLayer { layer in
                layer.translateBy(x: x, y: y)
                layer.rotate(by: .radians(Double(angle)))
                layer.fill(
                    petal,
                    with: .linearGradient(
                        Gradient(colors: [
                            tone.opacity(Double(alpha * 0.62)),
                            Color.white.opacity(Double(alpha * 0.28)),
                            tone.opacity(Double(alpha))
                        ]),
                        startPoint: CGPoint(x: -width / 2, y: 0),
                        endPoint: CGPoint(x: width / 2, y: 0)
                    )
                )
                var vein = Path()
                vein.move(to: CGPoint(x: -width * 0.34, y: height * 0.06))
                vein.addCurve(
                    to: CGPoint(x: width * 0.34, y: -height * 0.03),
                    control1: CGPoint(
                        x: -width * 0.04,
                        y: -height * 0.18
                    ),
                    control2: CGPoint(
                        x: width * 0.08,
                        y: -height * 0.20
                    )
                )
                layer.stroke(
                    vein,
                    with: .color(
                        Color.white.opacity(Double(alpha * 0.24))
                    ),
                    lineWidth: max(0.35, width * 0.035)
                )
            }
        }
    }

    private func drawBlossoms(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        drawFloatingPetals(
            &context,
            size: size,
            phase: phase,
            colors: [
                Color(hex: 0xFFD2E8),
                Color(hex: 0xE6C5FF),
                Color(hex: 0xFFF0F8)
            ]
        )
        for index in 0..<10 {
            let x = size.width
                * CGFloat((index * 29) % 91 + 4) / 100
            let y = size.height
                * CGFloat((index * 43) % 78 + 6) / 100
                + sin(phase * .pi * 2 + CGFloat(index)) * 2
            for petal in 0..<5 {
                let angle = CGFloat(petal) / 5 * .pi * 2
                context.fill(
                    Path(ellipseIn: CGRect(
                        x: x + cos(angle) * 3.2 - 2.3,
                        y: y + sin(angle) * 3.2 - 2.3,
                        width: 4.6,
                        height: 4.6
                    )),
                    with: .color(Color.white.opacity(0.19))
                )
            }
        }
    }

    private func drawQingmingRain(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        for index in 0..<26 {
            let seed = CGFloat(index)
            let fall = (
                phase * 1.24 + seed * 0.113
            ).truncatingRemainder(dividingBy: 1)
            let x = size.width * (
                CGFloat((index * 53) % 103) / 103
            ) + fall * 24
            let y = size.height * (-0.12 + fall * 1.22)
            var rain = Path()
            rain.move(to: CGPoint(x: x, y: y))
            rain.addLine(to: CGPoint(x: x - 7, y: y + 22))
            context.stroke(
                rain,
                with: .color(
                    Color.white.opacity(dark ? 0.20 : 0.32)
                ),
                lineWidth: 0.7
            )
        }
        var willow = Path()
        willow.move(to: CGPoint(x: size.width * 0.06, y: -4))
        willow.addCurve(
            to: CGPoint(x: size.width * 0.18, y: size.height * 0.68),
            control1: CGPoint(x: size.width * 0.02, y: size.height * 0.20),
            control2: CGPoint(x: size.width * 0.10, y: size.height * 0.46)
        )
        context.stroke(
            willow,
            with: .color(Color(hex: 0x5E9B7A).opacity(0.20)),
            lineWidth: 1.1
        )
    }

    private func drawSunrise(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        let center = CGPoint(x: size.width * 0.78, y: size.height * 0.18)
        drawGlow(
            &context,
            center: center,
            radius: min(size.width, size.height) * 0.34,
            color: Color(hex: 0xFFE2A0).opacity(0.34)
        )
        for ray in 0..<11 {
            let angle = -0.2 + CGFloat(ray) * 0.18
            var line = Path()
            line.move(to: center)
            line.addLine(to: CGPoint(
                x: center.x + cos(angle) * size.width * 0.52,
                y: center.y + sin(angle) * size.width * 0.52
            ))
            context.stroke(
                line,
                with: .color(Color(hex: 0xFFE4AE).opacity(0.12)),
                lineWidth: 2
            )
        }
        for index in 0..<14 {
            let x = size.width
                * CGFloat((index * 31) % 97) / 97
            let y = size.height
                * CGFloat((index * 47) % 84) / 100
                + sin(phase * .pi * 2 + CGFloat(index)) * 3
            context.fill(
                Path(ellipseIn: CGRect(
                    x: x,
                    y: y,
                    width: 2.2,
                    height: 2.2
                )),
                with: .color(Color.white.opacity(0.34))
            )
        }
    }

    private func drawBubbles(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        for index in 0..<18 {
            let seed = CGFloat(index)
            let rise = (
                phase * 0.78 + seed * 0.139
            ).truncatingRemainder(dividingBy: 1)
            let x = size.width * (
                CGFloat((index * 37) % 95) / 95
            ) + sin(rise * .pi * 3 + seed) * 10
            let y = size.height * (1.05 - rise * 1.12)
            let side = 6 + CGFloat(index % 5) * 3.2
            let rect = CGRect(
                x: x - side / 2,
                y: y - side / 2,
                width: side,
                height: side
            )
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(Color.white.opacity(0.30)),
                lineWidth: 0.75
            )
            context.fill(
                Path(ellipseIn: CGRect(
                    x: rect.minX + side * 0.22,
                    y: rect.minY + side * 0.16,
                    width: side * 0.18,
                    height: side * 0.18
                )),
                with: .color(Color.white.opacity(0.46))
            )
        }
    }

    private func drawWaterRipples(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        for row in 0..<8 {
            let y = size.height
                * CGFloat(row + 1) / 9
            var path = Path()
            for step in 0...28 {
                let x = size.width * CGFloat(step) / 28
                let wave = sin(
                    CGFloat(step) * 0.62
                        + phase * .pi * 2
                        + CGFloat(row)
                ) * 2.4
                if step == 0 {
                    path.move(to: CGPoint(x: x, y: y + wave))
                } else {
                    path.addLine(to: CGPoint(x: x, y: y + wave))
                }
            }
            context.stroke(
                path,
                with: .color(
                    Color.white.opacity(dark ? 0.16 : 0.26)
                ),
                lineWidth: 0.8
            )
        }
    }

    private func drawStarryRiver(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        var river = Path()
        river.move(to: CGPoint(x: -20, y: size.height * 0.64))
        river.addCurve(
            to: CGPoint(x: size.width + 20, y: size.height * 0.18),
            control1: CGPoint(x: size.width * 0.30, y: size.height * 0.48),
            control2: CGPoint(x: size.width * 0.70, y: size.height * 0.34)
        )
        context.stroke(
            river,
            with: .linearGradient(
                Gradient(colors: [
                    Color(hex: 0xA7B8FF).opacity(0.08),
                    Color(hex: 0xFFB9DD).opacity(0.26),
                    Color(hex: 0xA7B8FF).opacity(0.08)
                ]),
                startPoint: CGPoint(x: 0, y: 0),
                endPoint: CGPoint(x: size.width, y: 0)
            ),
            lineWidth: 24
        )
        for index in 0..<42 {
            let seed = CGFloat(index)
            let x = size.width
                * CGFloat((index * 53) % 101) / 101
            let y = size.height
                * CGFloat((index * 29) % 91) / 100
            let twinkle = 0.35
                + 0.45 * (0.5 + 0.5 * sin(
                    phase * .pi * 6 + seed
                ))
            context.fill(
                Path(ellipseIn: CGRect(
                    x: x,
                    y: y,
                    width: 1.5 + CGFloat(index % 3) * 0.7,
                    height: 1.5 + CGFloat(index % 3) * 0.7
                )),
                with: .color(Color.white.opacity(Double(twinkle)))
            )
        }
    }

    private func drawMidAutumnMoon(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        let side = min(size.width, size.height) * 0.34
        let center = CGPoint(
            x: size.width * 0.78,
            y: size.height * 0.22
        )
        drawGlow(
            &context,
            center: center,
            radius: side * 1.15,
            color: Color(hex: 0xFFD98A).opacity(0.28)
        )
        let moon = CGRect(
            x: center.x - side / 2,
            y: center.y - side / 2,
            width: side,
            height: side
        )
        context.fill(
            Path(ellipseIn: moon),
            with: .radialGradient(
                Gradient(colors: [
                    Color(hex: 0xFFF8D9),
                    Color(hex: 0xFFE2A0),
                    Color(hex: 0xE8B86A)
                ]),
                center: CGPoint(
                    x: moon.minX + side * 0.38,
                    y: moon.minY + side * 0.34
                ),
                startRadius: 1,
                endRadius: side * 0.68
            )
        )
        for index in 0..<7 {
            let x = moon.minX + side * (
                0.24 + CGFloat((index * 23) % 55) / 100
            )
            let y = moon.minY + side * (
                0.25 + CGFloat((index * 31) % 52) / 100
            )
            context.fill(
                Path(ellipseIn: CGRect(
                    x: x,
                    y: y,
                    width: side * 0.09,
                    height: side * 0.055
                )),
                with: .color(Color(hex: 0xC8914D).opacity(0.16))
            )
        }
        let cloudY = size.height * 0.34
            + sin(phase * .pi * 2) * 3
        let cloud = Path(
            roundedRect: CGRect(
                x: center.x - side * 0.95,
                y: cloudY,
                width: side * 1.25,
                height: side * 0.18
            ),
            cornerRadius: side * 0.09
        )
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 7))
            layer.fill(
                cloud,
                with: .color(Color.white.opacity(0.18))
            )
        }
    }

    private func drawAutumnLeaves(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        let colors: [Color] = [
            Color(hex: 0xE6B25E),
            Color(hex: 0xD98A3D),
            Color(hex: 0xA8B96A),
            Color(hex: 0xC9824A)
        ]
        for index in 0..<18 {
            let seed = CGFloat(index)
            let fall = (
                phase * 0.82 + seed * 0.139
            ).truncatingRemainder(dividingBy: 1)
            let x = size.width * (
                CGFloat((index * 43) % 101) / 101
            ) + sin(fall * .pi * 2 + seed) * 16
            let y = size.height * (-0.08 + fall * 1.16)
            let angle = fall * .pi * 2.8 + seed * 0.6
            let length = 7 + CGFloat(index % 4) * 1.8
            context.drawLayer { layer in
                layer.translateBy(x: x, y: y)
                layer.rotate(by: .radians(Double(angle)))
                layer.fill(
                    Path(ellipseIn: CGRect(
                        x: -length / 2,
                        y: -length * 0.22,
                        width: length,
                        height: length * 0.44
                    )),
                    with: .color(
                        colors[index % colors.count]
                            .opacity(0.52)
                    )
                )
            }
        }
    }

    private func drawWinterSnow(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        // Quiet daily snowfall: sparse flakes, soft contrast and no busy
        // foreground movement.
        let count = mode == .conversation ? 11 : 15
        for index in 0..<count {
            let seed = CGFloat(index)
            let fall = (
                phase * (0.25 + CGFloat(index % 4) * 0.035)
                    + seed * 0.173
            ).truncatingRemainder(dividingBy: 1)
            let depth = 0.32
                + CGFloat((index * 11) % 7) / 11
            let x = size.width * (
                CGFloat((index * 43) % 97) / 97
            )
                + sin(
                    fall * .pi * 2 + seed * 0.72
                ) * (7 + seed.truncatingRemainder(dividingBy: 9))
            let y = size.height * (-0.12 + fall * 1.24)
            let side = (0.92 + CGFloat(index % 4) * 0.43)
                * depth
            context.fill(
                Path(
                    ellipseIn: CGRect(
                        x: x - side,
                        y: y - side,
                        width: side * 2,
                        height: side * 2
                    )
                ),
                with: .radialGradient(
                    Gradient(colors: [
                        Color(hex: 0xF5F5F6).opacity(
                            Double(0.38 * depth)
                        ),
                        Color(hex: 0xD0D2D6).opacity(
                            Double(0.14 * depth)
                        ),
                        Color.clear
                    ]),
                    center: CGPoint(x: x, y: y),
                    startRadius: 0,
                    endRadius: side * 2.4
                )
            )
        }
    }

    private func drawSnow(
        _ context: inout GraphicsContext,
        size: CGSize,
        phase: CGFloat
    ) {
        let count = mode == .conversation ? 8 : 12
        for index in 0..<count {
            let seed = CGFloat(index)
            let fall = (
                phase * (0.54 + CGFloat(index % 4) * 0.055)
                    + seed * 0.131
            ).truncatingRemainder(dividingBy: 1)
            let x = size.width * (
                CGFloat((index * 37) % 97) / 97
            )
                + sin(fall * .pi * 2 + seed) * (7 + seed.truncatingRemainder(dividingBy: 9))
            let y = size.height * (-0.08 + fall * 1.16)
            let depth = 0.46 + CGFloat((index * 13) % 6) / 9
            let side = (1.8 + CGFloat(index % 5) * 1.05) * depth
            context.fill(
                Path(
                    ellipseIn: CGRect(
                        x: x - side,
                        y: y - side,
                        width: side * 2,
                        height: side * 2
                    )
                ),
                with: .radialGradient(
                    Gradient(colors: [
                        Color.white.opacity(Double(0.84 * depth)),
                        Color(hex: 0xEAF5FF)
                            .opacity(Double(0.40 * depth)),
                        Color.clear
                    ]),
                    center: CGPoint(x: x, y: y),
                    startRadius: 0,
                    endRadius: side * 2
                )
            )
        }
        let bokehColors: [Color] = [
            Color(hex: 0xFFE6AA),
            Color(hex: 0xC8E8D4),
            Color(hex: 0xF8D7DC)
        ]
        for index in 0..<(mode == .conversation ? 4 : 7) {
            let x = size.width
                * CGFloat((index * 41) % 91 + 5) / 100
            let y = size.height
                * CGFloat((index * 59) % 78 + 8) / 100
            let radius = 8 + CGFloat(index % 3) * 5
                + sin(phase * .pi * 2 + CGFloat(index)) * 1.2
            drawGlow(
                &context,
                center: CGPoint(x: x, y: y),
                radius: radius,
                color: bokehColors[index % bokehColors.count]
                    .opacity(dark ? 0.24 : 0.20)
            )
        }
    }

    private func drawGlow(
        _ context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        color: Color
    ) {
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: max(2, radius * 0.38)))
            layer.fill(
                Path(ellipseIn: CGRect(
                    x: center.x - radius,
                    y: center.y - radius,
                    width: radius * 2,
                    height: radius * 2
                )),
                with: .radialGradient(
                    Gradient(colors: [
                        color,
                        color.opacity(0.42),
                        Color.clear
                    ]),
                    center: center,
                    startRadius: 0,
                    endRadius: radius
                )
            )
        }
    }
}

struct FestivalSnowOverlay: View {
    var dark: Bool
    var count: Int = 16

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private var animationsPaused: Bool {
        reduceMotion || scenePhase != .active
    }

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1 / 12,
                paused: animationsPaused
            )
        ) { timeline in
            Canvas { context, size in
                let raw = timeline.date
                    .timeIntervalSinceReferenceDate
                let phase = animationsPaused
                    ? CGFloat(0.31)
                    : CGFloat(
                        raw.truncatingRemainder(dividingBy: 20) / 20
                    )
                let total = max(28, count * 2)
                for index in 0..<total {
                    let seed = CGFloat(index)
                    let depth = 0.42
                        + CGFloat((index * 17) % 7) / 11
                    let fall = (
                        phase * (0.24 + CGFloat(index % 4) * 0.035)
                            + seed * 0.167
                    ).truncatingRemainder(dividingBy: 1)
                    let fallProgress = CGFloat(
                        pow(Double(fall), 1.22)
                    )
                    let drift = sin(
                        fall * .pi * 2 + seed * 0.81
                    ) * (5 + seed.truncatingRemainder(dividingBy: 8))
                    let x = size.width * (
                        CGFloat((index * 47 + 9) % 97) / 97
                    ) + drift
                    let y = size.height * (-0.10 + fallProgress * 1.20)
                    let vertical = min(
                        1,
                        max(0, y / max(1, size.height))
                    )
                    let perspective = 1.18 - vertical * 0.78
                    let heightFade = 1.05 - vertical * 0.58
                    let side = (0.95 + CGFloat(index % 5) * 0.38)
                        * depth
                        * perspective

                    if !dark {
                        context.fill(
                            Path(
                                ellipseIn: CGRect(
                                    x: x - side + 0.55,
                                    y: y - side + 0.8,
                                    width: side * 2,
                                    height: side * 2
                                )
                            ),
                            with: .color(
                                    Color(hex: 0x6C6E74)
                                    .opacity(
                                        Double(0.08 * depth * heightFade)
                                    )
                            )
                        )
                    }

                    context.fill(
                        Path(
                            ellipseIn: CGRect(
                                x: x - side,
                                y: y - side,
                                width: side * 2,
                                height: side * 2
                            )
                        ),
                        with: .radialGradient(
                            Gradient(colors: [
                                Color.white.opacity(
                                    Double(
                                        (dark ? 0.50 : 0.54) * depth
                                            * heightFade
                                    )
                                ),
                                Color(hex: dark ? 0xD5D7DB : 0xE0E1E4)
                                    .opacity(
                                        Double(
                                            (dark ? 0.20 : 0.24) * depth
                                                * heightFade
                                        )
                                    ),
                                Color.clear
                            ]),
                            center: CGPoint(x: x, y: y),
                            startRadius: 0,
                            endRadius: side * 2.35
                        )
                    )

                    if index.isMultiple(of: 5), side > 0.72 {
                        let arm = side * 2.8
                        let rotation = phase
                            * CGFloat(index + 1)
                            * 0.18
                            + seed * 0.31
                        var crystal = Path()
                        for ray in 0..<6 {
                            let angle = CGFloat(ray) * .pi / 3
                                + rotation
                            let ux = cos(angle)
                            let uy = sin(angle)
                            crystal.move(to: CGPoint(x: x, y: y))
                            crystal.addLine(
                                to: CGPoint(
                                    x: x + ux * arm,
                                    y: y + uy * arm
                                )
                            )
                            for branch in [
                                CGFloat(0.46),
                                CGFloat(0.68)
                            ] {
                                let root = CGPoint(
                                    x: x + ux * arm * branch,
                                    y: y + uy * arm * branch
                                )
                                let branchLength = arm
                                    * (branch == 0.46 ? 0.30 : 0.22)
                                for direction in [-1.0, 1.0] {
                                    let branchAngle = angle
                                        + CGFloat(direction)
                                            * .pi / 3.25
                                    crystal.move(to: root)
                                    crystal.addLine(
                                        to: CGPoint(
                                            x: root.x
                                                + cos(branchAngle)
                                                    * branchLength,
                                            y: root.y
                                                + sin(branchAngle)
                                                    * branchLength
                                        )
                                    )
                                }
                            }
                        }
                        context.stroke(
                            crystal,
                            with: .color(
                                Color.white.opacity(
                                    dark ? 0.34 : 0.38
                                )
                            ),
                            lineWidth: 0.42
                        )
                        context.fill(
                            Path(
                                ellipseIn: CGRect(
                                    x: x - 1.15,
                                    y: y - 1.15,
                                    width: 2.3,
                                    height: 2.3
                                )
                            ),
                            with: .color(
                                Color.white.opacity(
                                    dark ? 0.54 : 0.58
                                )
                            )
                        )
                    }

                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct FestivalGiftPaperGrain: View {
    let dark: Bool

    var body: some View {
        Canvas { context, size in
            for index in 0..<64 {
                let x = size.width
                    * CGFloat((index * 37 + 13) % 97) / 100
                let y = size.height
                    * CGFloat((index * 61 + 7) % 101) / 100
                let side = 0.45 + CGFloat(index % 4) * 0.17
                context.fill(
                    Path(
                        ellipseIn: CGRect(
                            x: x,
                            y: y,
                            width: side,
                            height: side
                        )
                    ),
                    with: .color(
                        Color.white.opacity(dark ? 0.042 : 0.065)
                    )
                )
            }
            for index in 1..<8 {
                let x = size.width * CGFloat(index) / 8
                var line = Path()
                line.move(to: CGPoint(x: x, y: 0))
                line.addLine(
                    to: CGPoint(
                        x: x - size.width * 0.14,
                        y: size.height
                    )
                )
                context.stroke(
                    line,
                    with: .color(
                        Color.white.opacity(dark ? 0.018 : 0.042)
                    ),
                    lineWidth: 0.45
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct FestivalGreetingOverlay: View {
    let occasion: FestivalOccasion
    let onClose: () -> Void

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var cardPresented = false
    @State private var foilSweep: CGFloat = -1.05

    private var dark: Bool {
        scheme == .dark
    }

    private var foilBorder: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(dark ? 0.22 : 0.82),
                occasion.theme.accent(dark: dark).opacity(0.78),
                occasion.theme.secondary(dark: dark).opacity(0.56),
                Color.white.opacity(dark ? 0.16 : 0.72)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 560
            ZStack {
                ZStack {
                    Color.black.opacity(dark ? 0.50 : 0.34)
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .opacity(dark ? 0.30 : 0.20)
                }
                .ignoresSafeArea()
                .onTapGesture(perform: dismiss)

                card(compact: compact)
                    .frame(maxWidth: compact ? 310 : 342)
                    .rotation3DEffect(
                        .degrees(cardPresented ? 0 : -3.2),
                        axis: (x: 0, y: 1, z: 0),
                        anchor: .bottom
                    )
                    .scaleEffect(cardPresented ? 1 : 0.92)
                    .offset(y: cardPresented ? 0 : 24)
                    .opacity(cardPresented ? 1 : 0)
                    .overlay {
                        if !reduceMotion {
                            GeometryReader { cardProxy in
                                LinearGradient(
                                    colors: [
                                        .clear,
                                        Color.white.opacity(
                                            dark ? 0.16 : 0.28
                                        ),
                                        .clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                .frame(
                                    width: cardProxy.size.width * 0.30,
                                    height: cardProxy.size.height * 1.45
                                )
                                .rotationEffect(.degrees(16))
                                .offset(
                                    x: cardProxy.size.width * foilSweep,
                                    y: -cardProxy.size.height * 0.22
                                )
                                .blendMode(.screen)
                            }
                            .clipShape(
                                RoundedRectangle(
                                    cornerRadius: compact ? 25 : 32,
                                    style: .continuous
                                )
                            )
                            .allowsHitTesting(false)
                        }
                    }
                    .padding(.horizontal, 18)
            }
            .onAppear {
                guard !cardPresented else { return }
                if reduceMotion {
                    cardPresented = true
                    foilSweep = 1.25
                } else {
                    withAnimation(
                        .interactiveSpring(
                            response: 0.58,
                            dampingFraction: 0.82,
                            blendDuration: 0.05
                        )
                    ) {
                        cardPresented = true
                    }
                    withAnimation(
                        .easeInOut(duration: 0.92).delay(0.16)
                    ) {
                        foilSweep = 1.24
                    }
                }
            }
        }
        .task(id: occasion.id) {
            try? await Task.sleep(nanoseconds: 5_200_000_000)
            guard !Task.isCancelled else { return }
            onClose()
        }
        .transition(
            reduceMotion
                ? .opacity
                : .opacity.combined(
                    with: .scale(scale: 0.94, anchor: .center)
                )
        )
        .zIndex(10_000)
    }

    private func card(compact: Bool) -> some View {
        let shape = RoundedRectangle(
            cornerRadius: compact ? 25 : 32,
            style: .continuous
        )
        return VStack(spacing: 0) {
            header(compact: compact)
            VStack(spacing: compact ? 8 : 12) {
                HStack(spacing: 9) {
                    Rectangle()
                        .fill(
                            occasion.theme.accent(dark: dark)
                                .opacity(0.34)
                        )
                        .frame(height: 0.5)
                    Text(occasion.badge)
                        .font(.system(
                            size: compact ? 9.5 : 10.5,
                            weight: .semibold
                        ))
                        .tracking(1.05)
                        .foregroundStyle(
                            occasion.theme.secondary(dark: dark)
                        )
                        .fixedSize()
                    Rectangle()
                        .fill(
                            occasion.theme.accent(dark: dark)
                                .opacity(0.34)
                        )
                        .frame(height: 0.5)
                }

                Text(occasion.title)
                    .font(.system(
                        size: compact ? 23 : 28,
                        weight: .semibold,
                        design: .serif
                    ))
                    .tracking(-0.35)
                    .foregroundStyle(C.label)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)

                Text(occasion.message)
                    .font(systemTextFont(
                        compact ? 13 : 14.5,
                        .regular,
                        relativeTo: .body
                    ))
                    .foregroundStyle(C.subLabel)
                    .multilineTextAlignment(.center)
                    .lineSpacing(compact ? 2.5 : 4)
                    .lineLimit(compact ? 3 : 5)

                HStack(spacing: 7) {
                    Capsule()
                        .fill(
                            occasion.theme.accent(dark: dark)
                                .opacity(0.42)
                        )
                        .frame(width: 28, height: 0.5)
                    Circle()
                        .fill(
                            occasion.theme.secondary(dark: dark)
                                .opacity(0.76)
                        )
                        .frame(width: 4.5, height: 4.5)
                    Capsule()
                        .fill(
                            occasion.theme.accent(dark: dark)
                                .opacity(0.42)
                        )
                        .frame(width: 28, height: 0.5)
                }

                Text(festivalCopy(
                    "星言 · 敬赠",
                    "XINGYAN · WITH CARE",
                    "XINGYAN · С ЗАБОТОЙ"
                ))
                .font(.system(
                    size: compact ? 10.5 : 11.5,
                    weight: .medium,
                    design: .serif
                ))
                .tracking(0.7)
                .foregroundStyle(
                    occasion.theme.secondary(dark: dark)
                        .opacity(0.92)
                )

                Button(action: dismiss) {
                    Text(festivalCopy(
                        "收下祝福",
                        "Receive",
                        "Принять"
                    ))
                    .font(systemTextFont(
                        compact ? 14.5 : 15.5,
                        .semibold,
                        relativeTo: .body
                    ))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: compact ? 42 : 46)
                    .background(
                        Capsule(style: .continuous)
                            .fill(
                                dark
                                    ? Color.white.opacity(0.11)
                                    : Color(hex: 0x19191B)
                            )
                    )
                    .overlay {
                        Capsule(style: .continuous)
                            .stroke(foilBorder, lineWidth: 0.85)
                    }
                }
                .buttonStyle(XDesignPressStyle(scale: 0.97))
                .padding(.top, compact ? 2 : 4)
            }
            .padding(.horizontal, compact ? 19 : 24)
            .padding(.top, compact ? 12 : 17)
            .padding(.bottom, compact ? 14 : 22)
            .background {
                ZStack {
                    occasion.theme.cardSurface(dark: dark)
                    LinearGradient(
                        colors: [
                            occasion.theme.accent(dark: dark)
                                .opacity(dark ? 0.11 : 0.055),
                            Color.clear,
                            Color.black.opacity(dark ? 0.08 : 0.015)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    FestivalGiftPaperGrain(dark: dark)
                }
            }
        }
        .clipShape(shape)
        .overlay {
            shape.stroke(foilBorder, lineWidth: 1.05)
        }
        .overlay {
            shape
                .stroke(
                    Color.white.opacity(dark ? 0.10 : 0.42),
                    lineWidth: 0.55
                )
                .padding(4)
        }
        .shadow(
            color: Color.black.opacity(dark ? 0.52 : 0.24),
            radius: compact ? 24 : 34,
            y: compact ? 10 : 16
        )
        .shadow(
            color: occasion.theme.accent(dark: dark)
                .opacity(dark ? 0.12 : 0.07),
            radius: 24,
            y: 8
        )
    }

    private func header(compact: Bool) -> some View {
        ZStack {
            FestivalAtmosphereBackdrop(
                theme: occasion.theme,
                mode: .card,
                dark: dark
            )
            GeometryReader { proxy in
                ZStack {
                    Circle()
                        .stroke(
                            Color.white.opacity(dark ? 0.10 : 0.28),
                            lineWidth: 0.6
                        )
                        .frame(width: 176, height: 176)
                        .offset(
                            x: proxy.size.width * 0.22,
                            y: 36
                        )
                    Circle()
                        .stroke(
                            occasion.theme.secondary(dark: dark)
                                .opacity(dark ? 0.16 : 0.22),
                            lineWidth: 0.55
                        )
                        .frame(width: 228, height: 228)
                        .offset(
                            x: -proxy.size.width * 0.25,
                            y: 70
                        )
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .clear,
                                    Color.white.opacity(
                                        dark ? 0.10 : 0.24
                                    ),
                                    .clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 24)
                        .rotationEffect(.degrees(-17))
                        .offset(y: 35)
                        .blendMode(.screen)
                }
            }
            LinearGradient(
                colors: [
                    Color.clear,
                    occasion.theme.cardSurface(dark: dark)
                        .opacity(dark ? 0.30 : 0.20),
                    occasion.theme.cardSurface(dark: dark)
                        .opacity(dark ? 0.72 : 0.58)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            VStack(spacing: compact ? 5 : 7) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(
                                        dark ? 0.15 : 0.52
                                    ),
                                    occasion.theme.accent(dark: dark)
                                        .opacity(dark ? 0.12 : 0.06),
                                    Color.clear
                                ],
                                center: .center,
                                startRadius: 1,
                                endRadius: compact ? 33 : 39
                            )
                        )
                    Circle()
                        .stroke(foilBorder, lineWidth: 1.05)
                    Circle()
                        .stroke(
                            Color.white.opacity(dark ? 0.10 : 0.48),
                            lineWidth: 0.45
                        )
                        .padding(4.5)
                    FestivalEmblem(
                        occasion: occasion,
                        dark: dark
                    )
                    .frame(
                        width: compact ? 43 : 52,
                        height: compact ? 43 : 52
                    )
                }
                .frame(
                    width: compact ? 62 : 72,
                    height: compact ? 62 : 72
                )
                .shadow(
                    color: Color.black.opacity(dark ? 0.28 : 0.12),
                    radius: 10,
                    y: 5
                )

                Text("XINGYAN · " + festivalCopy(
                    "正式节日礼卡",
                    "FESTIVAL GIFT CARD",
                    "ПРАЗДНИЧНАЯ ОТКРЫТКА"
                ))
                .font(.system(
                    size: compact ? 8.5 : 9.5,
                    weight: .semibold
                ))
                .tracking(1.45)
                .foregroundStyle(
                    dark
                        ? Color.white.opacity(0.86)
                        : C.label.opacity(0.86)
                )
            }
        }
        .frame(height: compact ? 108 : 162)
        .clipped()
    }

    private func dismiss() {
        UISelectionFeedbackGenerator().selectionChanged()
        onClose()
    }
}

private struct FestivalEmblem: View {
    let occasion: FestivalOccasion
    let dark: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(dark ? 0.22 : 0.62),
                            occasion.theme.accent(dark: dark)
                                .opacity(dark ? 0.16 : 0.08),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 1,
                        endRadius: 27
                    )
                )
            if occasion.kind == .valentine {
                ZStack {
                    ForEach(0..<5, id: \.self) { index in
                        Ellipse()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(hex: 0xFFF3F7)
                                            .opacity(dark ? 0.78 : 0.92),
                                        occasion.theme.accent(dark: dark)
                                            .opacity(0.92)
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 12, height: 23)
                            .rotationEffect(.degrees(Double(index) * 72))
                            .offset(y: -7)
                    }
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(hex: 0xFFE7BA),
                                    occasion.theme.accent(dark: dark)
                                ],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: 5
                            )
                        )
                        .frame(width: 8, height: 8)
                }
            } else {
                ZStack {
                    Image(systemName: occasion.kind.previewSymbol)
                        .font(.system(size: 23, weight: .medium))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(dark ? 0.78 : 0.94),
                                    occasion.theme.accent(dark: dark)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Circle()
                        .fill(occasion.theme.secondary(dark: dark))
                        .frame(width: 3.5, height: 3.5)
                        .offset(x: 16, y: -12)
                        .shadow(
                            color: occasion.theme.accent(dark: dark).opacity(0.72),
                            radius: 3
                        )
                    Circle()
                        .fill(Color.white.opacity(0.78))
                        .frame(width: 2.5, height: 2.5)
                        .offset(x: -15, y: 12)
                }
            }
        }
        .overlay {
            Circle()
                .stroke(
                    Color.white.opacity(dark ? 0.13 : 0.50),
                    lineWidth: 0.65
                )
        }
    }
}

struct FestivalBlessingCard: View {
    let occasion: FestivalOccasion

    @Environment(\.colorScheme) private var scheme

    private var dark: Bool {
        scheme == .dark
    }

    private var foilBorder: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(dark ? 0.18 : 0.72),
                occasion.theme.accent(dark: dark).opacity(0.62),
                occasion.theme.secondary(dark: dark).opacity(0.42),
                Color.white.opacity(dark ? 0.12 : 0.58)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        HStack(spacing: 12) {
            artwork
            details
            Spacer(minLength: 0)
        }
        .padding(10)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .fill(occasion.theme.cardSurface(dark: dark))
                LinearGradient(
                    colors: [
                        occasion.theme.accent(dark: dark)
                            .opacity(dark ? 0.10 : 0.05),
                        Color.clear,
                        Color.black.opacity(dark ? 0.07 : 0.015)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(
                    RoundedRectangle(
                        cornerRadius: 23,
                        style: .continuous
                    )
                )
                FestivalGiftPaperGrain(dark: dark)
                    .clipShape(
                        RoundedRectangle(
                            cornerRadius: 23,
                            style: .continuous
                        )
                    )
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 23, style: .continuous)
                .stroke(foilBorder, lineWidth: 0.8)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .stroke(
                    Color.white.opacity(dark ? 0.07 : 0.36),
                    lineWidth: 0.45
                )
                .padding(4)
        }
        .shadow(
            color: Color.black.opacity(dark ? 0.20 : 0.06),
            radius: 13,
            y: 5
        )
        .shadow(
            color: occasion.theme.accent(dark: dark)
                .opacity(dark ? 0.07 : 0.04),
            radius: 12,
            y: 3
        )
    }

    private var artwork: some View {
        ZStack {
            FestivalAtmosphereBackdrop(
                theme: occasion.theme,
                mode: .card,
                dark: dark
            )
            LinearGradient(
                colors: [
                    Color.clear,
                    Color.white.opacity(dark ? 0.04 : 0.14),
                    occasion.theme.cardSurface(dark: dark)
                        .opacity(dark ? 0.36 : 0.26)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            VStack(spacing: 3) {
                ZStack {
                    Circle()
                        .stroke(foilBorder, lineWidth: 0.75)
                    FestivalEmblem(
                        occasion: occasion,
                        dark: dark
                    )
                    .frame(width: 36, height: 36)
                }
                .frame(width: 44, height: 44)
                Text("XINGYAN")
                    .font(.system(size: 6.3, weight: .bold))
                    .tracking(1.25)
                    .foregroundStyle(
                        dark
                            ? Color.white.opacity(0.84)
                            : C.label.opacity(0.82)
                    )
            }
        }
        .frame(width: 86, height: 72)
        .clipShape(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .stroke(foilBorder, lineWidth: 0.72)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(
                    Color.white.opacity(dark ? 0.08 : 0.34),
                    lineWidth: 0.4
                )
                .padding(3)
        }
        .shadow(
            color: Color.black.opacity(dark ? 0.18 : 0.07),
            radius: 6,
            y: 3
        )
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(occasion.badge)
                    .font(.system(size: 9.5, weight: .semibold))
                    .tracking(0.45)
                    .foregroundStyle(
                        occasion.theme.accent(dark: dark)
                    )
                Text(occasion.dateText)
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(C.time)
                    .monospacedDigit()
            }
            Text(occasion.title)
                .font(.system(
                    size: 16.5,
                    weight: .semibold,
                    design: .serif
                ))
                .foregroundStyle(C.label)
                .lineLimit(1)
                .minimumScaleFactor(0.84)
            Text(occasion.message)
                .font(systemTextFont(
                    11.5,
                    .regular,
                    relativeTo: .caption1
                ))
                .foregroundStyle(C.subLabel)
                .lineLimit(2)
            Text(festivalCopy(
                "星言节日礼卡",
                "XINGYAN GIFT CARD",
                "ОТКРЫТКА XINGYAN"
            ))
            .font(.system(size: 7.5, weight: .semibold))
            .tracking(0.85)
            .foregroundStyle(
                occasion.theme.secondary(dark: dark)
                    .opacity(0.82)
            )
        }
    }
}

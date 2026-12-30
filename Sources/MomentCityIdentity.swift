import Foundation

/// Resolves a stable city name without guessing from nearby distance.
///
/// Moment locations may contain a full address, a POI, or only the city name.
/// Keeping the matching rules here prevents each Moments surface from growing
/// its own incompatible interpretation of "same city".
enum MomentCityIdentity {
    private static let directRegions = ["北京", "上海", "天津", "重庆", "香港", "澳门"]
    private static let provinceStems = [
        "河北", "山西", "辽宁", "吉林", "黑龙江", "江苏", "浙江", "安徽",
        "福建", "江西", "山东", "河南", "湖北", "湖南", "广东", "海南",
        "四川", "贵州", "云南", "陕西", "甘肃", "青海", "台湾",
        "内蒙古", "广西", "西藏", "宁夏", "新疆"
    ]
    private static let countryPrefixes = ["中华人民共和国", "中国"]
    private static let provinceVariants: [String] = {
        let direct = directRegions.flatMap {
            [$0 + "特别行政区", $0 + "市", $0]
        }
        let autonomousRegions = [
            "内蒙古自治区", "广西壮族自治区", "西藏自治区",
            "宁夏回族自治区", "新疆维吾尔自治区"
        ]
        let autonomousStems = Set(["内蒙古", "广西", "西藏", "宁夏", "新疆"])
        let provinces = provinceStems
            .filter { !autonomousStems.contains($0) }
            .flatMap { [$0 + "省", $0] }
        let values = direct
            + autonomousRegions
            + Array(autonomousStems)
            + provinces
        return Array(Set(values)).sorted {
            if $0.count != $1.count { return $0.count > $1.count }
            return $0 < $1
        }
    }()

    static func resolvedCurrentCity(selectedCity: String,
                                    nearbyCity: String = "",
                                    user: User?) -> String {
        for candidate in [nearbyCity, selectedCity, user?.region ?? ""] {
            if let city = cityName(candidate) {
                return city
            }
        }
        if let province = user?.ipProvince,
           let city = directRegionName(removingCountryPrefix(normalize(province))) {
            return city
        }
        return ""
    }

    static func isSameCity(_ moment: Moment,
                           currentCity: String) -> Bool {
        guard let target = cityName(currentCity),
              target.count >= 2 else { return false }
        let normalizedTarget = searchText(target)

        let location = normalize(moment.location)
        if !location.isEmpty,
           searchText(location).contains(normalizedTarget) {
            return true
        }

        let authorRegion = normalize(moment.author?.region)
        guard !authorRegion.isEmpty,
              searchText(authorRegion).contains(normalizedTarget) else {
            return false
        }

        // A POI name often omits its city (for example "海岸城"). In that
        // case the author's region is the only trustworthy city signal. If
        // the location explicitly names another city, keep the post out.
        if !location.isEmpty,
           let explicit = explicitCityName(location),
           explicit != target {
            return false
        }
        return true
    }

    static func cityName(_ raw: String?) -> String? {
        guard let raw else { return nil }
        var text = normalize(raw)
        guard !text.isEmpty else { return nil }
        text = removingCountryPrefix(text)

        if let direct = directRegionName(text) {
            return direct
        }

        let parts = tokens(text)
        if parts.count > 1 {
            for part in parts {
                let cleaned = removingCountryPrefix(part)
                guard !cleaned.isEmpty,
                      !isProvinceOnly(cleaned) else { continue }
                if let city = cityCandidate(cleaned) {
                    return city
                }
            }
        }

        let remainder = removeLeadingProvince(text)
        if let city = cityBeforeAdministrativeSuffix(remainder) {
            return city
        }
        guard !isProvinceOnly(remainder) else { return nil }
        let candidate = removingCountryPrefix(remainder)
        return isPlausibleCity(candidate) ? candidate : nil
    }

    private static func explicitCityName(_ raw: String) -> String? {
        var text = removingCountryPrefix(normalize(raw))
        if let direct = directRegionName(text) {
            return direct
        }
        for part in tokens(text) {
            if let city = cityBeforeAdministrativeSuffix(part) {
                return city
            }
        }
        text = removeLeadingProvince(text)
        return cityBeforeAdministrativeSuffix(text)
    }

    private static func cityCandidate(_ text: String) -> String? {
        if let city = cityBeforeAdministrativeSuffix(text) {
            return city
        }
        let candidate = removingCountryPrefix(text)
        guard isPlausibleCity(candidate),
              !isProvinceOnly(candidate) else { return nil }
        return candidate
    }

    private static func cityBeforeAdministrativeSuffix(_ text: String) -> String? {
        guard let marker = text.firstIndex(of: "市") else { return nil }
        let prefix = String(text[..<marker])
        let candidate = removingCountryPrefix(
            removeLeadingProvince(prefix)
        )
        guard isPlausibleCity(candidate),
              !isProvinceOnly(candidate) else { return nil }
        return candidate
    }

    private static func directRegionName(_ text: String) -> String? {
        for region in directRegions where text.hasPrefix(region) {
            return region
        }
        return nil
    }

    private static func removeLeadingProvince(_ text: String) -> String {
        for variant in provinceVariants where text.hasPrefix(variant) {
            let rest = String(text.dropFirst(variant.count))
            // "吉林市" is a prefecture-level city, not Jilin Province.
            // More generally, never peel a bare province stem off a city
            // suffix; only explicit province forms are unambiguous.
            if rest.hasPrefix("市"),
               !variant.hasSuffix("市"),
               !variant.hasSuffix("特别行政区") {
                continue
            }
            return rest.isEmpty ? text : rest
        }
        return text
    }

    private static func removingCountryPrefix(_ text: String) -> String {
        for prefix in countryPrefixes where text.hasPrefix(prefix) {
            return String(text.dropFirst(prefix.count))
        }
        return text
    }

    private static func isProvinceOnly(_ text: String) -> Bool {
        let cleaned = removingCountryPrefix(text)
        return provinceVariants.contains(cleaned)
            || provinceStems.contains(cleaned)
    }

    private static func isPlausibleCity(_ text: String) -> Bool {
        (2...8).contains(text.count)
    }

    private static func normalize(_ raw: String?) -> String {
        (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func tokens(_ text: String) -> [String] {
        let separators = CharacterSet.whitespacesAndNewlines
            .union(.punctuationCharacters)
            .union(.symbols)
        return text.components(separatedBy: separators).filter { !$0.isEmpty }
    }

    private static func searchText(_ text: String) -> String {
        String(
            text.filter { $0.isLetter || $0.isNumber }
        ).lowercased()
    }
}

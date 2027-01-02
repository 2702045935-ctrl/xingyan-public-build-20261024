import Foundation

public enum XingyanNearbyCore {
    public static let identifier = "xingyan.nearby"
}

public enum NearbyGeoCore {
    public static func distanceKm(lat1: Double, lng1: Double,
                                  lat2: Double, lng2: Double) -> Double {
        let radius = 6371.0
        let rad = Double.pi / 180
        let latDelta = (lat2 - lat1) * rad
        let lngDelta = (lng2 - lng1) * rad
        let h = pow(sin(latDelta / 2), 2)
            + cos(lat1 * rad) * cos(lat2 * rad) * pow(sin(lngDelta / 2), 2)
        return 2 * radius * asin(min(1, sqrt(h)))
    }

    public static func bearing(lat1: Double, lng1: Double,
                               lat2: Double, lng2: Double) -> Double {
        let rad = Double.pi / 180
        let p1 = lat1 * rad
        let p2 = lat2 * rad
        let delta = (lng2 - lng1) * rad
        let y = sin(delta) * cos(p2)
        let x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(delta)
        return (atan2(y, x) / rad + 360).truncatingRemainder(dividingBy: 360)
    }

    public static func projected(latitude: Double, longitude: Double,
                                 distanceKm: Double, bearing: Double)
        -> (latitude: Double, longitude: Double) {
        let angle = bearing * Double.pi / 180
        let latDelta = cos(angle) * distanceKm / 111.0
        let scale = max(0.18, cos(latitude * Double.pi / 180))
        let lngDelta = sin(angle) * distanceKm / (111.0 * scale)
        return (
            min(90, max(-90, latitude + latDelta)),
            longitude + lngDelta
        )
    }

    public static func roundedCoordinate(_ value: Double) -> Double {
        (value * 10000).rounded() / 10000
    }

    public static func approximateDistance(_ km: Double, language: String) -> String {
        if language == "en" {
            if km < 1 { return "Within \(max(100, Int(ceil(km * 10)) * 100)) m" }
            return String(format: "Within %.1f km", km)
        }
        if language == "ru" {
            if km < 1 { return "До \(max(100, Int(ceil(km * 10)) * 100)) м" }
            return String(format: "До %.1f км", km)
        }
        if language == "ja" {
            if km < 1 { return "\(max(100, Int(ceil(km * 10)) * 100))m以内" }
            return String(format: "%.1fkm以内", km)
        }
        if km < 1 { return "\(max(100, Int(ceil(km * 10)) * 100))米以内" }
        return String(format: "%.1f公里以内", km)
    }
}

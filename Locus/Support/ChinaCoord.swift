import CoreLocation
import Foundation

/// WGS-84 <-> GCJ-02 conversion for MapKit in mainland China.
enum ChinaCoord {
    private static let a = 6378245.0
    private static let ee = 0.00669342162296594323

    static func wgsToGcj(_ coordinate: CLLocationCoordinate2D) -> CLLocationCoordinate2D {
        if outOfChina(coordinate) { return coordinate }
        let dLat = transformLat(coordinate.longitude - 105.0, coordinate.latitude - 35.0)
        let dLng = transformLng(coordinate.longitude - 105.0, coordinate.latitude - 35.0)
        let radLat = coordinate.latitude / 180.0 * .pi
        var magic = sin(radLat)
        magic = 1 - ee * magic * magic
        let sqrtMagic = sqrt(magic)
        let lat = coordinate.latitude + (dLat * 180.0) / ((a * (1 - ee)) / (magic * sqrtMagic) * .pi)
        let lng = coordinate.longitude + (dLng * 180.0) / (a / sqrtMagic * cos(radLat) * .pi)
        return CLLocationCoordinate2D(latitude: lat, longitude: lng)
    }

    static func gcjToWgs(_ coordinate: CLLocationCoordinate2D) -> CLLocationCoordinate2D {
        if outOfChina(coordinate) { return coordinate }
        let gcj = wgsToGcj(coordinate)
        return CLLocationCoordinate2D(
            latitude: coordinate.latitude * 2 - gcj.latitude,
            longitude: coordinate.longitude * 2 - gcj.longitude
        )
    }

    private static func outOfChina(_ c: CLLocationCoordinate2D) -> Bool {
        c.longitude < 72.004 || c.longitude > 137.8347 || c.latitude < 0.8293 || c.latitude > 55.8271
    }

    private static func transformLat(_ x: Double, _ y: Double) -> Double {
        var ret = -100.0 + 2.0 * x + 3.0 * y + 0.2 * y * y + 0.1 * x * y + 0.2 * sqrt(abs(x))
        ret += (20.0 * sin(6.0 * x * .pi) + 20.0 * sin(2.0 * x * .pi)) * 2.0 / 3.0
        ret += (20.0 * sin(y * .pi) + 40.0 * sin(y / 3.0 * .pi)) * 2.0 / 3.0
        ret += (160.0 * sin(y / 12.0 * .pi) + 320 * sin(y * .pi / 30.0)) * 2.0 / 3.0
        return ret
    }

    private static func transformLng(_ x: Double, _ y: Double) -> Double {
        var ret = 300.0 + x + 2.0 * y + 0.1 * x * x + 0.1 * x * y + 0.1 * sqrt(abs(x))
        ret += (20.0 * sin(6.0 * x * .pi) + 20.0 * sin(2.0 * x * .pi)) * 2.0 / 3.0
        ret += (20.0 * sin(x * .pi) + 40.0 * sin(x / 3.0 * .pi)) * 2.0 / 3.0
        ret += (150.0 * sin(x / 12.0 * .pi) + 300.0 * sin(x / 30.0 * .pi)) * 2.0 / 3.0
        return ret
    }
}
